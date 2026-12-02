#!/usr/bin/env perl

# Runs one quarter of the test classes; see My::Test::Run.

use strict;
use warnings;

use lib 'xt/lib';
use My::Test::Run qw(test_classes shard_classes run_classes);

run_classes( shard_classes( 2, 4, test_classes() ) );
