Pod::Spec.new do |s|
  s.name             = 'calore_telefono'
  s.version          = '0.1.0'
  s.summary          = 'Stato termico e Risparmio energetico di iOS per Allusive.'
  s.homepage         = 'https://github.com/Cindrime/Affinity'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Allusive' => 'noreply@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '13.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
