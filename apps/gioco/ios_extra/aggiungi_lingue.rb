# Build per lo store: aggiunge al progetto iOS le 6 lingue di Allusive.
# - copia ios_extra/lingue/<xx>.lproj/InfoPlist.strings (testi dei permessi tradotti)
# - le registra in Xcode come gruppo «InfoPlist.strings» con una variante per lingua
# - dichiara le lingue al progetto (così l'App Store mostra le 6 lingue nella scheda)
# Si lancia da apps/gioco dopo `flutter create`.
require 'xcodeproj'
require 'fileutils'

LINGUE = %w[it en es pt-BR fr de]
progetto = Xcodeproj::Project.open('ios/Runner.xcodeproj')
app = progetto.targets.find { |t| t.name == 'Runner' } or abort('Target Runner mancante')
gruppo_runner = progetto.main_group.children.find { |g| g.respond_to?(:path) && g.path == 'Runner' } or abort('Gruppo Runner mancante')

variante = gruppo_runner.new_variant_group('InfoPlist.strings')
LINGUE.each do |l|
  FileUtils.mkdir_p("ios/Runner/#{l}.lproj")
  FileUtils.cp("ios_extra/lingue/#{l}.lproj/InfoPlist.strings", "ios/Runner/#{l}.lproj/InfoPlist.strings")
  ref = variante.new_reference("#{l}.lproj/InfoPlist.strings")
  ref.name = l
  ref.last_known_file_type = 'text.plist.strings'
end
app.resources_build_phase.add_file_reference(variante, true)

regioni = (progetto.root_object.known_regions + LINGUE + ['Base']).uniq
progetto.root_object.known_regions = regioni
progetto.save
puts "Lingue aggiunte: #{LINGUE.join(', ')}"
