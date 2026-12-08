# Build per l'App Store: firma MANUALE con il certificato «Apple Distribution» e i
# profili App Store creati in pubblica-store (fastlane, chiave API). Così non serve
# un iPhone registrato nel team, come invece vuole la firma automatica in archivio.
# Uso: ruby ios_extra/firma_manuale.rb TEAM "profilo app" "profilo widget"
require 'xcodeproj'

team, profilo_app, profilo_widget = ARGV
abort('Uso: firma_manuale.rb TEAM PROFILO_APP PROFILO_WIDGET') unless team && profilo_app && profilo_widget
progetto = Xcodeproj::Project.open('ios/Runner.xcodeproj')
{ 'Runner' => profilo_app, 'AllusiveWidget' => profilo_widget }.each do |nome, profilo|
  t = progetto.targets.find { |x| x.name == nome } or abort("Target #{nome} mancante")
  t.build_configurations.each do |c|
    s = c.build_settings
    s.delete('CODE_SIGNING_ALLOWED'); s.delete('CODE_SIGNING_REQUIRED')
    s['CODE_SIGN_STYLE'] = 'Manual'
    s['DEVELOPMENT_TEAM'] = team
    s['CODE_SIGN_IDENTITY'] = 'Apple Distribution'
    s['CODE_SIGN_IDENTITY[sdk=iphoneos*]'] = 'Apple Distribution'
    s['PROVISIONING_PROFILE_SPECIFIER'] = profilo
  end
end
progetto.save
puts "Firma manuale: Runner → #{profilo_app}, AllusiveWidget → #{profilo_widget}"
