# Aggiunge al progetto iOS (creato da `flutter create` in build-gioco) il widget
# «Daily» per la schermata Home (WidgetKit). Si lancia da apps/gioco dopo aver
# copiato ios_extra/AllusiveWidget in ios/AllusiveWidget e
# ios_extra/Runner.entitlements in ios/Runner/. Stesso schema dell'estensione
# «Condividi con Mira» di Surrexi.
require 'xcodeproj'
require_relative 'sfondo_avvio'
sfondo_avvio('ios/Runner/Base.lproj/Main.storyboard') if File.file?('ios/Runner/Base.lproj/Main.storyboard')

progetto = Xcodeproj::Project.open('ios/Runner.xcodeproj')
app = progetto.targets.find { |t| t.name == 'Runner' } or abort('Target Runner mancante')
abort('Widget già presente') if progetto.targets.any? { |t| t.name == 'AllusiveWidget' }

ext = progetto.new_target(:app_extension, 'AllusiveWidget', :ios, '14.0', nil, :swift)
gruppo = progetto.main_group.new_group('AllusiveWidget', 'AllusiveWidget')
ext.add_file_references([gruppo.new_reference('AllusiveWidget.swift')])
gruppo.new_reference('Info.plist')
gruppo.new_reference('AllusiveWidget.entitlements')

# Flutter usa anche la configurazione Profile.
ext.add_build_configuration('Profile', :release) unless ext.build_configurations.any? { |c| c.name == 'Profile' }
ext.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.affinityla.affinity.daily'
  s['PRODUCT_NAME'] = 'AllusiveWidget'
  s['INFOPLIST_FILE'] = 'AllusiveWidget/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = 'AllusiveWidget/AllusiveWidget.entitlements'
  s['SWIFT_VERSION'] = '5.0'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '14.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['CODE_SIGNING_ALLOWED'] = 'NO'
  s['CODE_SIGNING_REQUIRED'] = 'NO'
end

# L'app chiede lo stesso gruppo condiviso (dove home_widget scrive serie e Daily)
# e parte da iOS 14, come vuole home_widget.
gruppo_runner = progetto.main_group.children.find { |g| g.respond_to?(:path) && g.path == 'Runner' }
gruppo_runner&.new_reference('Runner.entitlements')
app.build_configurations.each do |c|
  c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '14.0'
end

# L'app contiene il widget (cartella PlugIns) e lo compila prima di sé.
app.add_dependency(ext)
incorpora = app.new_copy_files_build_phase('Embed Foundation Extensions')
incorpora.symbol_dst_subfolder_spec = :plug_ins
file = incorpora.add_file_reference(ext.product_reference, true)
file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

# Con Flutter la copia va prima dello script «Thin Binary», altrimenti Xcode
# segnala un ciclo tra le fasi del target Runner.
app.build_phases.delete(incorpora)
sottile = app.build_phases.index { |f| f.respond_to?(:name) && f.name.to_s.include?('Thin Binary') }
app.build_phases.insert(sottile || app.build_phases.length, incorpora)

progetto.save
puts "Widget AllusiveWidget aggiunto (fasi Runner: #{app.build_phases.map { |f| f.respond_to?(:name) && f.name ? f.name : f.isa }.join(', ')})"
