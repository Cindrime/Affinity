// Test di parità del nucleo C++ con il pacchetto reale. Non misura la UI.
#include "ios/Classes/R8.h"
#include <sqlite3.h>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

int main(int argc,char**argv) {
  if(argc!=3)return 1;
  std::ifstream scores(argv[2]);
  double it,pt;
  if(!(scores>>it>>pt)||!std::isfinite(it)||!std::isfinite(pt))return 1;
  sqlite3 *db=nullptr;
  if(sqlite3_open_v2((std::string(argv[1])+"/tokens.db").c_str(),&db,SQLITE_OPEN_READONLY,nullptr)!=SQLITE_OK)return 2;
  void *models[]={r8_new(argv[1],0),r8_new(argv[1],1)};
  struct Pair {const char *l,*s,*w;double expected;};
  for(auto p:std::vector<Pair>{{"it","candela","fuoco",it},{"pt","vela","fogo",pt}}){
    sqlite3_stmt *q=nullptr;
    if(sqlite3_prepare_v2(db,"SELECT a.e,a.d,b.e,b.d,b.i FROM words a,words b WHERE a.l=? AND b.l=a.l AND a.w=? AND b.w=?",-1,&q,nullptr)!=SQLITE_OK)return 3;
    sqlite3_bind_text(q,1,p.l,-1,SQLITE_STATIC);
    sqlite3_bind_text(q,2,p.s,-1,SQLITE_STATIC);
    sqlite3_bind_text(q,3,p.w,-1,SQLITE_STATIC);
    if(sqlite3_step(q)!=SQLITE_ROW)return 4;
    double total=0;
    for(int i=0;i<2;i++){
      int dim=i==0?384:768;
      float vectors[2][768],paired[2][768];
      int tokens[2][32],counts[2];
      for(int side=0;side<2;side++){
        int k=i+2*side, bytes=sqlite3_column_bytes(q,k);
        if(bytes<4 || bytes>128 || bytes%4!=0)return 7;
        counts[side]=bytes/4;
        std::memcpy(tokens[side],sqlite3_column_blob(q,k),bytes);
        if(r8_vector(models[i],tokens[side],bytes/4,vectors[side],dim)!=dim)return 8;
      }
      if(r8_pair(models[i],tokens[0],counts[0],tokens[1],counts[1],paired[0],paired[1],dim)!=dim)return 9;
      float batch=r8_head(models[i],p.l,paired[0],paired[1],dim,sqlite3_column_int(q,4));
      float x=r8_head(models[i],p.l,vectors[0],vectors[1],dim,sqlite3_column_int(q,4));
      if(!std::isfinite(batch)||std::abs(batch-x)>.01||!std::isfinite(x)||x<0||x>100)return 5;
      total+=x/2;
    }
    sqlite3_finalize(q);
    printf("%s %.6f\n",p.l,total);
    if(std::abs(total-p.expected)>.01)return 6;
  }
  for(auto m:models)r8_free(m);
  sqlite3_close(db);
}
