package Test::SNMP::Info::Layer2::MikrotikSwOS;

use Test::Class::Most parent => 'My::Test::Class';

sub setup : Tests(setup) {
    my $test = shift;
    $test->SUPER::setup;
    $test->{info}->cache(
        {   '_description' => 'CSS106-1G-4P-1S SwOS v2.20',
            '_id'          => '.1.3.6.1.4.1.14988.2',
        }
    );
}

sub device_type : Tests(5) {
    my $test = shift;
    my $info = $test->{info};
    is( $info->device_type(), $test->class,
        'CSS106 without sysServices selects the SwOS class' );

    for my $description (
        'CSS326-24G-2S+ SwOS v2.18',
        'CSS610-8P-2S+ SwOS v2.20',
        'CSS610-8P-2S+ SwOS v2.21'
        )
    {
        $info->cache( { '_description' => $description } );
        is( $info->device_type(), $test->class,
            "SwOS class selected for $description" );
    }

    $info->cache(
        { '_description' => 'RouterOS RB750Gr3', '_layers' => 78 } );
    is( $info->device_type(),
        'SNMP::Info::Layer3::Mikrotik',
        'RouterOS with the same enterprise keeps its existing class'
    );
}

sub vendor : Tests(1) {
    is( shift->{info}->vendor(), 'mikrotik', 'MikroTik vendor' );
}

sub os : Tests(1) {
    is( shift->{info}->os(), 'swos', 'SwOS operating system' );
}

sub layers : Tests(2) {
    my $info = shift->{info};
    is( $info->layers(), '00000010',
        'Missing sysServices defaults to Layer 2' );
    $info->cache( { '_layers' => 6 } );
    is( $info->layers(), '00000110', 'Reported sysServices is preserved' );
}

sub model : Tests(1) {
    is( shift->{info}->model(), 'CSS106-1G-4P-1S', 'Model from sysDescr' );
}

sub os_ver : Tests(2) {
    my $info = shift->{info};
    is( $info->os_ver(), '2.20', 'Firmware version from sysDescr' );
    $info->cache( { '_description' => 'CSS106-1G-4P-1S SwOS' } );
    is( $info->os_ver(), undef,
        'Unreported firmware version stays undefined' );
}

sub mac_and_poe : Tests(4) {
    my $info = shift->{info};
    $info->cache(
        {   '_mac'           => pack( 'H*', '020000000002' ),
            '_mt_poe_status' => 1,
            '_mt_poe_power'  => 1,
        }
    );
    $info->{store}{mt_poe_status}
        = { 2 => 'poweredOn', 3 => 'disabled' };
    $info->{store}{mt_poe_power} = { 2 => 12, 3 => 0 };

    is( $info->mac(), '02:00:00:00:00:02',
        'Reports the device MAC address from ifPhysAddress.1' );
    is_deeply(
        $info->peth_port_ifindex(),
        { '1.2' => 2, '1.3' => 3 },
        'MikroTik PoE ports map to interface indexes'
    );
    is_deeply(
        $info->peth_port_status(),
        { '1.2' => 'deliveringPower', '1.3' => 'disabled' },
        'Reports MikroTik PoE status'
    );
    is_deeply(
        $info->peth_port_power(),
        { '1.2' => 1200, '1.3' => 0 },
        'Reports MikroTik PoE power in milliwatts'
    );
}

sub forwarding_to_interface : Tests(2) {
    my $info = shift->{info};
    my $iid  = '2.0.0.0.0.1';
    $info->{sess}{Data} = {
        'BRIDGE-MIB::dot1dTpFdbAddress' =>
            { $iid => pack( 'C6', split /\./, $iid ) },
        'BRIDGE-MIB::dot1dTpFdbPort'       => { $iid => 2 },
        'BRIDGE-MIB::dot1dBasePortIfIndex' => { 2    => 2 },
        'IF-MIB::ifIndex'                  => { 2    => 2 },
        'IF-MIB::ifDescr'                  => { 2    => 'Camera' },
    };
    is( $info->fw_mac()->{$iid},
        '02:00:00:00:00:01', 'Learns MAC from BRIDGE-MIB' );
    my $bridge_port = $info->fw_port()->{$iid};
    my $ifindex     = $info->bp_index()->{$bridge_port};
    is( $info->interfaces()->{$ifindex},
        'Camera', 'Learnt MAC resolves to a port' );
}

1;
