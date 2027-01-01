package Test::SNMP::Info::Layer7::Viptela;

use Test::Class::Most parent => 'My::Test::Class';
use SNMP::Info::Layer7::Viptela;

my $DEVICES = '.1.3.6.1.4.1.41916.3.2';

sub setup : Tests(setup) {
    my $test = shift;
    $test->SUPER::setup;
    $test->{info}->cache({
        '_description'      => 'Viptela SNMP agent',
        '_id'               => "$DEVICES.12",
        '_layers'           => 72,
        '_os_ver'           => '20.18.5',
        '_viptela_services' => 'vBond',
        '_viptela_serial'   => 'None',
        'store'             => {},
    });
}

sub device_type : Tests(+2) {
    my $test = shift;
    $test->SUPER::device_type;

    $test->{info}{_id} = "$DEVICES.1";
    is($test->{info}->device_type(), 'SNMP::Info::Layer7::Viptela',
        'Controller detected');

    $test->{info}{_description} = 'Linux KEMP 4.14.137 x86_64';
    $test->{info}{_id} = '.1.3.6.1.4.1.12196.250.10';
    is($test->{info}->device_type(), 'SNMP::Info::Layer7::Kemp',
        'Other vendor with the same sysServices keeps its own class');
}

sub vendor : Tests(1) {
    is(shift->{info}->vendor(), 'cisco', 'Vendor');
}

sub os : Tests(1) {
    is(shift->{info}->os(), 'viptela', 'OS');
}

sub os_ver : Tests(2) {
    my $test = shift;
    is($test->{info}->os_ver(), '20.18.5', 'Cached version');
    $test->{info}->clear_cache();
    is($test->{info}->os_ver(), undef, 'No version returns undef');
}

sub model : Tests(9) {
    my $test = shift;
    my $info = $test->{info};
    is($info->model(), 'vbond', 'vEdge Cloud running vBond');

    # A validator on 26.2.1 reports the sysObjectID of a controller
    $info->{_id} = "$DEVICES.1";
    is($info->model(), 'vbond', 'vBond with the vSmart sysObjectID');
    $info->{_id} = "$DEVICES.12";

    $info->{_viptela_services} = '';
    is($info->model(), 'vedgeCloud', 'Plain vEdge Cloud');

    $info->{_id} = "$DEVICES.122";
    is($info->model(), 'nfvis-C8300-UCPE-1N20', 'NFVIS model');
    $info->{_id} = "$DEVICES.999";
    like($info->model(), qr/\.999$/, 'Unlisted model keeps the sysObjectID');

    my %models = (1 => 'vsmart', 2 => 'vmanage', 3 => 'vbond');
    foreach my $id (sort keys %models) {
        $info->{_id} = "$DEVICES.$id";
        is($info->model(), $models{$id}, "Model $models{$id}");
    }

    $info->clear_cache();
    $info->{_id} = "$DEVICES.1";
    is($info->model(), 'vsmart', 'Services not available');
}

sub serial : Tests(4) {
    my $test = shift;
    my $info = $test->{info};
    is($info->serial(), undef, 'Literal None is not a serial');
    $info->{_viptela_serial} = '';
    is($info->serial(), undef, 'Empty serial');
    $info->{_viptela_serial} = 'SYNTHETIC0001';
    is($info->serial(), 'SYNTHETIC0001', 'Real serial');
    $info->clear_cache();
    is($info->serial(), undef, 'Missing serial');
}

1;
