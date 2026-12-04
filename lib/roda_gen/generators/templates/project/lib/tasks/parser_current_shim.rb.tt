# frozen_string_literal: true

# parser/current is frozen at Ruby 3.3 grammar and warns on every newer
# interpreter. Its README says to use prism's translation layer instead,
# but better_html (under erb_lint) passes a custom AST builder that the
# translation does not thread through, so its linters crash on plain
# AST::Node. Next best: declare the newest grammar the parser gem ships
# as current and mark parser/current loaded, then its version lookup, the
# ruby33 fallback and the warning never run.
require 'parser/ruby34'

Parser::CurrentRuby = Parser::Ruby34
$LOADED_FEATURES << File.join(Gem.loaded_specs['parser'].full_gem_path, 'lib', 'parser', 'current.rb')
