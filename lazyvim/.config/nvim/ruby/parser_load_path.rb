# frozen_string_literal: true

# HACK: a gem whose require paths include a subdir with its own parser.rb (cron-parser: lib/cron) shadows the parser
# gem, so RuboCop's `require "parser"` gets the wrong file and ruby-lsp dies with `uninitialized constant Parser`.
# Loaded into ruby-lsp through RUBYOPT (lua/plugins/ruby-language.lua); `bundle exec` puts bundler/setup first, so the
# bundle's paths are in place here. Drops every load path dir outside the parser gem that holds a parser.rb. Not
# bundled yet (ruby-lsp's first process, `bundle install` of its composed bundle) = parser not loaded = no-op.
if (parser = Gem.loaded_specs["parser"])
  own = parser.full_require_paths
  $LOAD_PATH.reject! { |dir| !own.include?(dir) && File.exist?(File.join(dir, "parser.rb")) }
end
