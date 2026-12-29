#import "AllusiveR8Plugin.h"
#import "R8.h"
#import <sqlite3.h>
#import <mach/mach.h>
#include <cmath>
#include <cstring>

static NSString *const versionR8 = @"r9-ed-8079056ea689-hh8-v1";
static NSNumber *footprint() {
  task_vm_info_data_t info{};
  mach_msg_type_number_t n = TASK_VM_INFO_COUNT;
  if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &n) != KERN_SUCCESS) return @(-1);
  return @(info.phys_footprint / 1048576);
}
static id fail(NSString *reason) {
  return [FlutterError errorWithCode:reason message:versionR8 details:nil];
}
struct Statement {
  sqlite3_stmt *p = nullptr;
  ~Statement(){sqlite3_finalize(p);}
  bool open(sqlite3 *db, const char *sql, NSArray<NSString *> *args) {
    if(sqlite3_prepare_v2(db,sql,-1,&p,nullptr)!=SQLITE_OK) return false;
    int i=0;
    for(NSString *v in args)
      if(sqlite3_bind_text(p,++i,v.UTF8String,-1,SQLITE_TRANSIENT)!=SQLITE_OK) return false;
    return true;
  }
};

@implementation AllusiveR8Plugin {
  dispatch_queue_t _queue;
  sqlite3 *_tokens, *_cache;
  void *_models[2];
  NSCache<NSString*,NSData*> *_vectors;
}
+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar>*)registrar {
  FlutterMethodChannel *channel = [FlutterMethodChannel methodChannelWithName:@"allusive/r8" binaryMessenger:registrar.messenger];
  AllusiveR8Plugin *plugin = [AllusiveR8Plugin new];
  plugin->_vectors = [NSCache new];
  plugin->_vectors.totalCostLimit = 16*1024*1024;
  plugin->_queue = dispatch_queue_create("allusive.r8", DISPATCH_QUEUE_SERIAL);
  [registrar addMethodCallDelegate:plugin channel:channel];
}
- (void)dealloc {
  for(auto m:_models) r8_free(m);
  sqlite3_close(_tokens);
  sqlite3_close(_cache);
}
- (void)handleMethodCall:(FlutterMethodCall*)call result:(FlutterResult)result {
  if(![call.method isEqual:@"score"]) {result(FlutterMethodNotImplemented);return;}
  dispatch_async(_queue, ^{
    @autoreleasepool {
      id value = [self score:call.arguments];
      dispatch_async(dispatch_get_main_queue(), ^{result(value);});
    }
  });
}
- (id)score:(NSDictionary *)args {
  NSString *lang=args[@"locale"], *s=args[@"solution"], *w=args[@"guess"];
  if(![@[@"it",@"fr",@"de",@"es",@"en",@"pt-BR"] containsObject:lang] ||
     ![s isKindOfClass:NSString.class] || ![w isKindOfClass:NSString.class] ||
     !s.length || !w.length || s.length>64 || w.length>64 || [s caseInsensitiveCompare:w]==NSOrderedSame)
    return fail(@"invalid");
  NSString *l=[lang isEqual:@"pt-BR"]?@"pt":lang;
  NSString *dir=[NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:@"AllusiveModel"];
  if(!dir) return fail(@"missing_bundle");
  if(!_tokens){
    NSString *db=[dir stringByAppendingPathComponent:@"tokens.db"];
    if(sqlite3_open_v2(db.fileSystemRepresentation,&_tokens,SQLITE_OPEN_READONLY,nullptr)!=SQLITE_OK){
      sqlite3_close(_tokens);_tokens=nullptr;return fail(@"tokens");
    }
  }
  if(!_cache){
    NSURL *base=[NSFileManager.defaultManager URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:YES error:nil];
    if(!base) return fail(@"storage");
    NSURL *db=[base URLByAppendingPathComponent:@"r8.sqlite"];
    if(sqlite3_open(db.fileSystemRepresentation,&_cache)!=SQLITE_OK ||
       sqlite3_exec(_cache,"CREATE TABLE IF NOT EXISTS scores(v,l,s,w,x INTEGER,PRIMARY KEY(v,l,s,w)) WITHOUT ROWID",nullptr,nullptr,nullptr)!=SQLITE_OK) {
      sqlite3_close(_cache);_cache=nullptr;return fail(@"storage");
    }
    [db setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
  }
  Statement a,b;
  const char *query="SELECT i,e,d FROM words WHERE l=? AND w=?";
  if(!a.open(_tokens,query,@[l,s]) || !b.open(_tokens,query,@[l,w]) ||
      sqlite3_step(a.p)!=SQLITE_ROW || sqlite3_step(b.p)!=SQLITE_ROW) return fail(@"dictionary");
  NSArray *key=@[versionR8,lang,s,w];
  {
    Statement hit;
    if(!hit.open(_cache,"SELECT x FROM scores WHERE v=? AND l=? AND s=? AND w=?",key))return fail(@"cache");
    int rc=sqlite3_step(hit.p);
    if(rc==SQLITE_ROW) {
      if([args[@"fresh"] boolValue])return fail(@"seen");
      return @{@"source":@"cache",@"version":versionR8,@"cents":@(sqlite3_column_int(hit.p,0))};
    }
    if(rc!=SQLITE_DONE)return fail(@"cache");
  }
  NSString *phase=(!_models[0] && !_models[1]) ? @"cold" : @"warm";
  NSNumber *before=footprint();
  double start=NSProcessInfo.processInfo.systemUptime;
  double sum=0;
  int encoded=0;
  for(int j=0;j<2;j++){
    if(!_models[j])_models[j]=r8_new(dir.fileSystemRepresentation,j);
    if(!_models[j])return fail(@"weights");
    int k=j+1;
    int n=j==0?384:768;
    float vectors[2][768];
    int ids[2][32], counts[2]={0,0};
    NSString *tags[2];
    for(int side=0;side<2;side++){
      sqlite3_stmt *q=side ? b.p : a.p;
      NSString *word=side ? w : s;
      NSString *tag=[NSString stringWithFormat:@"%@/%d/%@/%@",versionR8,j,l,word];
      tags[side]=tag;
      NSData *v=[args[@"fresh"] boolValue] ? nil : [_vectors objectForKey:tag];
      if(v && v.length==n*sizeof(float)){
        [v getBytes:vectors[side] length:v.length];
      }else{

        int size=sqlite3_column_bytes(q,k);
        if(size<=0 || size>sizeof(ids[side]) || size%4!=0)return fail(@"tokens");
        const void *blob=sqlite3_column_blob(q,k);
        if(!blob)return fail(@"tokens");
        memcpy(ids[side],blob,size);
        counts[side]=size/4;
      }
    }
    bool pair=counts[0] && counts[1];
    if(pair && r8_pair(_models[j],ids[0],counts[0],ids[1],counts[1],vectors[0],vectors[1],n)!=n)
      return fail(@"encoder");
    for(int side=0;side<2;side++){
      if(!counts[side])continue;
      if(!pair && r8_vector(_models[j],ids[side],counts[side],vectors[side],n)!=n)
        return fail(@"encoder");
      encoded++;
      NSData *data=[NSData dataWithBytes:vectors[side] length:n*sizeof(float)];
      [_vectors setObject:data forKey:tags[side] cost:data.length];
    }
    float x=r8_head(_models[j],l.UTF8String,vectors[0],vectors[1],n,sqlite3_column_int(b.p,0));
    if(!std::isfinite(x)||x<0||x>100)return fail(@"inference");
    sum+=x;
  }
  int cents=(int)fmin(9999,round(sum*50));
  double end=NSProcessInfo.processInfo.systemUptime;
  Statement save;
  if(!save.open(_cache,"INSERT INTO scores VALUES(?,?,?,?,?)",key) ||
     sqlite3_bind_int(save.p,5,cents)!=SQLITE_OK || sqlite3_step(save.p)!=SQLITE_DONE)return fail(@"save");
  return @{@"source":(encoded ? @"native-ed" : @"head-ed"),@"encoded":@(encoded),@"phase":phase,@"version":versionR8,@"cents":@(cents),
           @"ms":@(lround((end-start)*1000)),
           @"sqliteMs":@(lround((NSProcessInfo.processInfo.systemUptime-end)*1000)),
           @"before":before,@"after":footprint()};
}
@end
