# Test::SNMP::Info::Layer3::AvayaGateway

package Test::SNMP::Info::Layer3::AvayaGateway;

use Test::Class::Most parent => 'My::Test::Class';
use SNMP::Info::Layer3::AvayaGateway;

sub setup : Tests(setup) {
    my $test = shift;
    $test->SUPER::setup;

    # Values from a G450 walk; no loaded MIB names the sysObjectID
    $test->{info}->cache(
        {   '_layers'      => 70,
            '_description' =>
                'Avaya Inc., G450 Media Gateway, SW Version 42.32.0',
            '_id'  => '.1.3.6.1.4.1.6889.1.45.103.8',
            '_mac' => pack( 'H*', '02005e10002d' ),
        }
    );
}

sub device_type : Tests(4) {
    my $info = shift->{info};

    is( $info->device_type(),
        'SNMP::Info::Layer3::AvayaGateway',
        'Media gateway selected'
    );

    $info->{_description} = 'Avaya Inc., C360 Stackable Switch';
    is( $info->device_type(), 'SNMP::Info::Layer3',
        'Other Avaya product keeps the generic class' );

    $info->{_id}          = '.1.3.6.1.4.1.6889.1.69.2.1';
    $info->{_description} = 'Avaya Inc., G450 Media Gateway';
    is( $info->device_type(), 'SNMP::Info::Layer3',
        'Other Avaya product branch keeps the generic class' );

    $info->{_id} = '.1.3.6.1.4.1.6889.1.450.1';
    is( $info->device_type(), 'SNMP::Info::Layer3',
        'Branch number is matched whole' );
}

sub vendor : Tests(1) {
    is( shift->{info}->vendor(), 'avaya', 'Vendor' );
}

sub os : Tests(1) {
    is( shift->{info}->os(), 'avaya', 'OS' );
}

sub os_ver : Tests(3) {
    my $info = shift->{info};

    is( $info->os_ver(), '42.32.0', 'Version from sysDescr' );

    $info->{_description} = 'Avaya Inc., G450 Media Gateway';
    is( $info->os_ver(), undef, 'No version in sysDescr' );

    $info->clear_cache();
    is( $info->os_ver(), undef, 'No sysDescr' );
}

sub model : Tests(3) {
    my $info = shift->{info};

    is( $info->model(), 'G450', 'Model from sysDescr' );

    $info->{_description} = 'Avaya Inc.';
    like( $info->model(), qr/6889\.1\.45\.103\.8$/,
        'Inherited model without one in sysDescr' );

    $info->clear_cache();
    is( $info->model(), undef, 'No data' );
}

sub mac : Tests(1) {
    is( shift->{info}->mac(),
        '02:00:5e:10:00:2d', 'Bridge address, as neighbors see it' );
}

1;
