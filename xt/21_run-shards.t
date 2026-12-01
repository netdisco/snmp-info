#!/usr/bin/env perl

# The test classes are split across xt/21_run-N.t. These make sure the
# split loses no class and runs none twice.

use strict;
use warnings;

use lib 'xt/lib';
use Test::More;
use My::Test::Run qw(sort_classes test_classes shard_classes);

my @classes = map {"T::C$_"} reverse 1 .. 11;

subtest 'shard_classes__four_shards__cover_every_class_exactly_once' => sub {
    my @seen = map { shard_classes( $_, 4, @classes ) } 1 .. 4;
    is_deeply(
        [ sort @seen ],
        [ sort @classes ],
        'the shards together hold every class once'
    );
};

subtest 'shard_classes__unsorted_input__is_independent_of_input_order' =>
    sub {
    is_deeply(
        [ shard_classes( 2, 4, @classes ) ],
        [ shard_classes( 2, 4, reverse @classes ) ],
        'a shard holds the same classes whatever order they arrive in'
    );
    };

subtest
    'shard_classes__fewer_classes_than_shards__leaves_later_shards_empty' =>
    sub {
    is_deeply( [ shard_classes( 1, 4, 'T::A' ) ],
        ['T::A'], 'the first shard takes the class' );
    is_deeply( [ shard_classes( 4, 4, 'T::A' ) ],
        [], 'the last shard has nothing to run' );
    };

subtest 'shard_classes__shard_outside_range__dies_naming_the_range' => sub {
    for my $bad ( 0, 5, 'x' ) {
        eval { shard_classes( $bad, 4, @classes ) };
        like(
            $@,
            qr/^shard must be between 1 and 4, not \Q$bad\E/,
            "shard '$bad' is refused"
        );
    }
};

subtest 'sort_classes__mixed_depths__orders_by_depth_then_name' => sub {
    is_deeply(
        [ sort_classes( 'A::B::C', 'A::Z', 'A::B' ) ],
        [ 'A::B', 'A::Z', 'A::B::C' ],
        'shallower classes first, then by name'
    );
};

subtest 'test_classes__real_tree__every_class_in_exactly_one_shard' => sub {
    my @all  = test_classes();
    my @seen = map { shard_classes( $_, 4, @all ) } 1 .. 4;
    is_deeply(
        [ sort @seen ],
        [ sort @all ],
        'the four shards together run every test class once'
    );
    ok( ( grep { $_ eq 'Test::SNMP::Info' } @all ),
        'the generic Test::SNMP::Info class is included'
    );
    is( ( scalar grep {/^My::/} @all ),
        0, 'no helper module is collected as a test class' );
};

subtest 'shard_files__as_wired__each_runs_its_own_shard_of_the_same_count' =>
    sub {
    my @files = sort glob 'xt/21_run-[0-9]*.t';
    my ( @numbers, %counts );
    for my $file (@files) {
        open my $fh, '<', $file or die "cannot read $file: $!\n";
        my ($call) = grep {/shard_classes\(/} <$fh>;
        my ( $number, $count )
            = ( $call // '' ) =~ /shard_classes\(\s*(\d+)\s*,\s*(\d+)/;
        ok( defined $number, "$file calls shard_classes(N, M, ...)" );
        push @numbers, $number // 0;
        $counts{ $count // 0 } = 1;
    }
    is_deeply(
        [ keys %counts ],
        [ scalar @files ],
        'every shard file splits into as many shards as there are files'
    );
    is_deeply(
        [ sort { $a <=> $b } @numbers ],
        [ 1 .. @files ],
        'the shard files run shards 1 to N, each once'
    );
    };

subtest 'run_t__no_arguments__skips' => sub {
    my $out = `$^X xt/21_run.t`;
    is( $? >> 8, 0, 'the one-class entry point exits 0 when it skips' );
    like(
        $out,
        qr/^1\.\.0 # SKIP run by xt\/21_run-N\.t/m,
        'the one-class entry point skips when given no class'
    );
};

done_testing;
