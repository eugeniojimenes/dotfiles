#!/usr/bin/env bats

# Fake gem dirs and a fake `parser` spec stand in for a bundle: the file runs as RUBYOPT loads it, then $LOAD_PATH is
# printed one dir per line.
setup() {
  load "${BATS_TEST_DIRNAME%/tests/unit/*}/tests/helpers/common"
  fix=$REPO/lazyvim/.config/nvim/ruby/parser_load_path.rb
  gems=$BATS_TEST_TMPDIR/gems
  mkdir -p "$gems"/parser/lib "$gems"/cron-parser/lib/cron "$gems"/other/lib
  touch "$gems"/parser/lib/parser.rb "$gems"/cron-parser/lib/cron/parser.rb "$gems"/other/lib/other.rb
}

# $1: with or without the parser spec loaded.
load_path() {
  ruby -e '
    gems, loaded = ARGV
    $LOAD_PATH.replace(%W[#{gems}/cron-parser/lib/cron #{gems}/cron-parser/lib #{gems}/parser/lib #{gems}/other/lib])
    Gem.loaded_specs["parser"] = Struct.new(:full_require_paths).new(["#{gems}/parser/lib"]) if loaded == "loaded"
    load ENV.fetch("FIX")
    puts $LOAD_PATH
  ' "$gems" "$1"
}

@test "bundled: a dir outside the parser gem holding parser.rb is dropped, the rest kept in order" {
  FIX=$fix run load_path loaded
  assert_success
  assert_output "$gems/cron-parser/lib
$gems/parser/lib
$gems/other/lib"
}

@test "parser gem not loaded (no bundle yet): load path untouched" {
  FIX=$fix run load_path none
  assert_success
  assert_line "$gems/cron-parser/lib/cron"
}
