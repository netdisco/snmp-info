package Test::SNMP::Info::Layer3::PrismaSDWAN;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::PrismaSDWAN;

sub setup : Tests(setup) {
    my $test = shift;
    $test->SUPER::setup;

    $test->{info}->cache(
        {   '_description' => 'ion 9200 ( 6.3.6-b10 )',
            '_id'          => '.1.3.6.1.4.1.50114.11.1.10.9200',
            'store'        => {},
        }
    );
}

sub device_type : Tests(4) {
    my $test = shift;
    my $info = SNMP::Info->new(
        Session => $test->mock_session,
        Offline => 1,
        Cache   => $test->{info}->cache(),
    );

    is( $info->device_type(), $test->class(),
        'Physical ION is recognized without sysServices' );

    $info->cache( { '_id' => '.1.3.6.1.4.1.50114.11.1.11.3102' } );
    is( $info->device_type(), $test->class(),
        'Virtual ION product OID selects the same class' );

    $info->cache( { '_id' => '.1.3.6.1.4.1.50114.10.2' } );
    is( $info->device_type(), 'SNMP::Info',
        'CloudGenix management OIDs do not match the product branches' );

    $info->cache(
        {   '_id'          => '.1.3.6.1.4.1.25461.2.3.47',
            '_description' => 'Palo Alto Networks PA-440',
            '_layers'      => 4,
        }
    );
    is( $info->device_type(),
        'SNMP::Info::Layer3::PaloAlto',
        'PAN-OS firewalls retain their existing class'
    );
}

sub vendor : Tests(1) {
    my $test = shift;
    is( $test->{info}->vendor(), 'palo alto networks', 'Returns the vendor' );
}

sub os : Tests(1) {
    my $test = shift;
    is( $test->{info}->os(), 'prisma sd-wan', 'Returns the OS family' );
}

sub model : Tests(3) {
    my $test = shift;
    my $info = $test->{info};

    is( $info->model(), 'ION 9200', 'Reads the model from sysDescr' );

    $info->cache( { '_description' => 'ION 1200-S-C-NA (6.3.6-b10)' } );
    is( $info->model(), 'ION 1200-S-C-NA', 'Retains the full model suffix' );

    my $unknown_id = '.1.3.6.1.4.1.50114.11.1.10.99999';
    $info->cache(
        { '_description' => 'Prisma SD-WAN', '_id' => $unknown_id } );
    like(
        $info->model(),
        qr/\.50114\.11\.1\.10\.99999\z/,
        'Unknown product falls back to its OID'
    );
}

sub os_ver : Tests(3) {
    my $test = shift;
    my $info = $test->{info};

    is( $info->os_ver(), '6.3.6-b10', 'Retains the build suffix' );

    $info->cache(
        {   '_description' => 'ION 9200 (unknown)',
            '_e_parent'    => 1,
            '_e_class'     => 1,
            'store'        => {
                'e_parent' => { 1 => 0 },
                'e_class'  => { 1 => 0 },
                'e_swver'  => { 1 => '6.3.7-b1' },
            },
        }
    );
    $test->mock_session->{Data}{'ENTITY-MIB::entPhysicalSoftwareRev'}
        = { 1 => '6.3.7-b1' };
    is( $info->os_ver(), '6.3.7-b1',
        'Falls back to the ENTITY-MIB root entry' );

    $test->mock_session->{Data} = {};
    $info->cache( { 'store' => { 'e_swver' => {} } } );
    is( $info->os_ver(), undef, 'Leaves missing firmware undefined' );
}

sub layers : Tests(2) {
    my $test = shift;
    my $info = $test->{info};

    is( $info->layers(), '00000100',
        'Reports Layer 3 if sysServices is absent' );

    $info->cache( { '_layers' => 6 } );
    is( $info->layers(), '00000110', 'Honors reported sysServices' );
}

sub interfaces : Tests(1) {
    my $test = shift;
    my $info = $test->{info};

    $info->cache(
        {   '_i_index'       => 1,
            '_i_description' => 1,
            'store'          => {
                'i_index'       => { 1 => 1,    7 => 7 },
                'i_description' => { 1 => 'lo', 7 => 'port7' },
            }
        }
    );
    is_deeply(
        $info->interfaces(),
        { 1 => 1, 7 => 7 },
        'Keeps ifIndex values instead of replacing them with ifDescr'
    );
}

sub i_subinterfaces : Tests(3) {
    my $test  = shift;
    my $info  = $test->{info};
    my %names = (
        24 => '12',
        38 => '12.180',
        59 => '12.220',
        25 => '13',
        26 => '13',
        60 => '13.220',
        61 => '12.0',
        62 => '12.4095',
        63 => '12.220.5',
        64 => '14.220',
        66 => '12.221',
    );
    my %types = map { $_ => 'ethernetCsmacd' } keys %names;
    $types{66} = 'tunnel';

    my $data = {
        '_i_name' => 1,
        '_i_type' => 1,
        'store'   => { 'i_name' => \%names, 'i_type' => \%types },
    };
    $info->cache($data);

    is_deeply(
        $info->i_subinterfaces(),
        { 24 => [ 38, 59 ] },
        'Uses matching raw Ethernet names and skips ambiguous or invalid tags'
    );
    is_deeply( $info->i_vlan(), {},
        'Subinterfaces do not imply a bridge PVID' );

    $types{59}                       = 'l3ipvlan';
    $data->{'_i_stack_status'}       = 1;
    $data->{store}{'i_stack_status'} = { '59.25' => 'active' };
    $info->cache($data);
    is_deeply(
        $info->i_subinterfaces(),
        { 25 => [59] },
        'The interface stack takes precedence over name-based relationships'
    );
}

1;
