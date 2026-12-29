Pod::Spec.new do |s|
  s.name = 'allusive_r8'
  s.version = '0.1.0'
  s.summary = 'Affinità locale Allusive'
  s.homepage = 'https://github.com/Cindrime/Affinity'
  s.license = 'Proprietary'
  s.author = 'Allusive'
  s.source = { :path => '.' }
  s.source_files = 'Classes/**/*.{h,mm,cpp}'
  s.public_header_files = 'Classes/AllusiveR8Plugin.h'
  s.resources = 'R8.bundle' if File.directory?(File.join(__dir__, 'R8.bundle'))
  s.dependency 'Flutter'
  s.platform = :ios, '14.0'
  s.frameworks = 'Accelerate'
  s.libraries = 'sqlite3', 'c++'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'CLANG_CXX_LANGUAGE_STANDARD' => 'c++17', 'GCC_ENABLE_CPP_EXCEPTIONS' => 'YES' }
end
