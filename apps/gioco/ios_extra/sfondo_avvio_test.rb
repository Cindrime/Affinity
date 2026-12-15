# ruby ios_extra/sfondo_avvio_test.rb <copia temporanea di Main.storyboard>
require_relative 'sfondo_avvio'
file = ARGV.fetch(0)
prima = File.read(file)
raise unless sfondo_avvio(file)
dopo = File.read(file)
raise unless dopo.scan(/(?:red|green|blue)="([0-9.]+)"/).first(3).map { |v| (v.first.to_f * 255).round } == [13, 16, 32]
raise unless dopo.sub(/<color key="backgroundColor"[^>]*\/>/, '') == prima.sub(/<color key="backgroundColor"[^>]*\/>/, '')
raise unless sfondo_avvio(file) && File.read(file) == dopo
