# Test::SNMP::Info::Layer2::Adtran

package Test::SNMP::Info::Layer2::Adtran;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer2::Adtran;

# Remove this startup override once we have full method coverage
sub startup : Tests(startup => 1) {
    my $test = shift;
    $test->SUPER::startup();

    $test->todo_methods(1);
}

# From ADTRAN-GENEVC-MIB, ADTRAN-GENMEF-MIB and ADTRAN-GENPORT-MIB, which
# netdisco-mibs does not have, so these cannot validate.
my @without_mib = qw/ad_mgmtevcvid ad_evcstag ad_menport ad_evcnamevid
    ad_mgmtevcports ad_evcmapuniport ad_evcmapevc ad_genportcustuse/;

sub setup : Tests(setup) {
    my $test = shift;
    $test->SUPER::setup;

    delete @{ $test->{info}->globals() }{@without_mib};
    delete @{ $test->{info}->funcs() }{@without_mib};

    # No snmpwalk, so the sysObjectID and forwarding entry are made up
    my $cache_data = {
        _layers     => 6,
        _id         => '.1.3.6.1.4.1.664.1.1',
        _qb_fw_port => 1,
        store       => { qb_fw_port => { '1.2.0.0.0.0.1' => 1 } },
    };
    $test->{info}->cache($cache_data);
}

sub vendor : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'vendor' );
    is( $test->{info}->vendor(), 'adtran', q(Vendor returns 'adtran') );
}

sub os : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'os' );
    is( $test->{info}->os(), 'aos', q(OS returns 'aos') );
}

sub layers : Tests(5) {
    my $test = shift;

    can_ok( $test->{info}, 'layers' );
    is( $test->{info}->layers(), '00000110', q(Original layers unmodified) );

    $test->{info}{_layers} = 4;
    is( $test->{info}->layers(),
        '00000110', q(Layer 2 added when there are forwarding entries) );

    delete $test->{info}{_qb_fw_port};
    is( $test->{info}->layers(),
        '00000100', q(Layer 2 not added without forwarding entries) );

    $test->{info}->clear_cache();
    is( $test->{info}->layers(), undef, q(No data returns undef layers) );
}

sub layers__no_answer_with_macs__returns_undef : Tests(2) {
    my $test = shift;

    $test->{info}{_layers} = undef;
    ok( scalar keys %{ $test->{info}->fw_mac() },
        q(The forwarding table has entries)
    );

    my $layers = eval { $test->{info}->layers() } // $@;
    is( $layers || undef, undef, q(An unanswered sysServices stays undef) );
}

1;
