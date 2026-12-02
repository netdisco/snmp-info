#!/usr/bin/env perl

# Runs the named test classes, e.g.
#   prove -Ilib -Ixt/lib xt/21_run.t :: Test::SNMP::Info::Layer7::Stormshield
# With no class it skips: the full run is xt/21_run-N.t, see My::Test::Run.

use strict;
use warnings;

use lib 'xt/lib';
use My::Test::Run qw(sort_classes run_classes);

if (@ARGV) {
    run_classes( sort_classes(@ARGV) );
}
else {
    print "1..0 # SKIP run by xt/21_run-N.t\n";
}
