package My::Test::Run;

# Runs Test::SNMP::Info test classes, one fresh perl each. Running them all
# from one test file was the longest test by far, so xt/21_run-N.t each run
# one share and the harness can run the shares in parallel. This module
# lives outside Test::SNMP::Info:: because findallmod would collect it there
# as a test class.

use strict;
use warnings;

use Exporter 'import';
use Module::Find;

our @EXPORT_OK = qw(sort_classes test_classes shard_classes run_classes);

our @BAD_MODULES = qw();

sub sort_classes {
    my @classes = @_;
    my @sorted  = sort {
        ( scalar split m/::/, $a ) <=> ( scalar split m/::/, $b )
            or $a cmp $b
    } @classes;
    return @sorted;
}

sub test_classes {
    return sort_classes( 'Test::SNMP::Info', findallmod 'Test::SNMP::Info' );
}

sub shard_classes {
    my ( $shard, $shards, @classes ) = @_;
    die "shard must be between 1 and $shards, not $shard\n"
        unless $shard =~ m/^\d+$/
        and $shard >= 1
        and $shard <= $shards;

    my @sorted = sort_classes(@classes);
    return @sorted[ grep { $_ % $shards == $shard - 1 } 0 .. $#sorted ];
}

sub run_classes {
    my @found = @_;

    # counts only classes in @found that are not BAD, so the TAP plan stays
    # correct when @found is a hand-picked subset
    my $total = scalar grep {
        my $m = $_;
        !grep { $_ eq $m } @BAD_MODULES
    } @found;
    my $count = 0;

    # fake test plan
    print "1..$total\n";

    foreach my $module (@found) {
        next if grep m/^${module}$/, @BAD_MODULES;

        my $preamble = <<'END_CODE_PREAMBLE';
    # this is to avoid annoying plan warnings with the way subtests are done
    {
      use Hook::LexWrap;
      use Test::Builder;
      no warnings 'redefine';
      wrap *Test::Builder::diag, pre => sub {
        $_[-1] = 1
          if $_[1] and $_[1] =~ m/Tests were run but no plan was declared/;
      };
    }
END_CODE_PREAMBLE

        my $code = <<"END_CODE";
    $module->builder->current_test($count);
    Test::More::subtest '$module' => sub { $module->runtests() };
END_CODE

        system( $^X, qw{-Ilib -Ixt/lib},
            "-M$module", '-e', $preamble . $code );
        ++$count;
    }
    return;
}

1;
