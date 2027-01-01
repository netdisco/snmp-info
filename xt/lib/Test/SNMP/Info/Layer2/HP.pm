# Test::SNMP::Info::Layer2::HP
#
# Copyright (c) 2018 Eric Miller
# All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#
#     * Redistributions of source code must retain the above copyright notice,
#       this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
#     * Neither the name of the University of California, Santa Cruz nor the
#       names of its contributors may be used to endorse or promote products
#       derived from this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
# LIABLE FOR # ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.

package Test::SNMP::Info::Layer2::HP;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer2::HP;

# Remove this startup override once we have full method coverage
sub startup : Tests(startup => 1) {
  my $test = shift;
  $test->SUPER::startup();

  $test->todo_methods(1);
}

sub setup : Tests(setup) {
  my $test = shift;
  $test->SUPER::setup;

  # Start with a common cache that will serve most tests
  my $cache_data = {
    '_layers' => 2,
    '_description' =>
      'HP J4887A ProCurve Switch 4104GL, revision G.05.02, ROM G.05.01',
    '_id'   => '.1.3.6.1.4.1.11.2.3.7.11.27',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub _capture_sets {
  my $test = shift;

  my @sets;
  $test->{info}{sess}->mock('set', sub {
    my ($session, $oid, $value) = @_;
    if (ref $oid) {
      push @sets, map { [@{$_}[0 .. 2]] } @{$oid};
      return 1;
    }
    my ($leaf, $iid) = split /[.]/, SNMP::translateObj($oid), 2;
    push @sets, [$leaf, $iid, $value];
    return 1;
  });
  return \@sets;
}

sub set_i_vlan : Tests(8) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'set_i_vlan');
  my $sets  = $test->_capture_sets();
  my $prime = sub {
    @$sets = ();
    $info->{"_$_"} = 1 foreach qw(qb_i_vlan qb_i_vlan_type qb_v_egress);
    $info->{store}{qb_i_vlan} = {1 => 10, 2 => 10, 3 => 10};
    $info->{store}{qb_i_vlan_type} = {3 => 'admitOnlyVlanTagged'};
    $info->{store}{qb_v_egress} = shift;
  };

  $prime->({10 => pack('B*', '11'), 20 => pack('B*', '00')});
  ok($info->set_i_vlan(20, 1), 'set_i_vlan__both_lists_served__succeeds');
  cmp_deeply($sets,
    [['dot1qPvid', 1, 20],
     ['dot1qVlanStaticEgressPorts', 10, pack('B*', '01')]],
    'set_i_vlan__both_lists_served__removes_only_the_port');

  $prime->({20 => pack('B*', '00')});
  ok(!$info->set_i_vlan(20, 1), 'set_i_vlan__old_vlan_list_missing__fails');
  cmp_deeply($sets, [], 'set_i_vlan__old_vlan_list_missing__sets_nothing');
  like($info->error() // '', qr/member ports of VLAN 10/,
    '... and reports why');

  $prime->({10 => pack('B*', '11'), 20 => pack('B*', '00')});
  ok($info->set_i_vlan(20, 3), 'set_i_vlan__tagged_only_port__succeeds');
  cmp_deeply($sets, [['dot1qPvid', 3, 20]],
    'set_i_vlan__tagged_only_port__sets_only_the_pvid');
}

sub os : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'hp', q(OS returns 'hp'));
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'hp', q(Vendor returns 'hp'));
}

sub model : Tests(25) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'model');

  # Exercise naming from HP-ICF-OID without requiring a device or recent MIBs.
  my @cases = (
    ['arubaStack2930M', '2930M Stack'],
    ['hpSwitchStack2930M', '2930M Stack'],
    ['arubaJL071A', '3810M-24G'],
    ['arubaJL072A', '3810M-48G'],
    ['arubaJL073A', '3810M-24G-PoE+'],
    ['arubaJL074A', '3810M-48G-PoE+'],
    ['arubaJL075A', '3810M-16SFP+'],
    ['arubaJL076A', '3810M-40G-8SR-PoE+'],
    ['arubaJL077A', '3810M-16SR-PoE+'],
    ['arubaSwitchR0M67A', '2930M-40G-8SR-PoE-Class6'],
    ['arubaSwitchR0M68A', '2930M-24SR-PoE-Class6'],
    ['arubaSwitchJL693A', '2930F-12G-PoE+-2G-2SFP+'],
    ['arubaSwitchJL692A', '2930F-8G-PoE+-2SFP+-TAA'],
    ['arubaSwitchJL263A', '2930F-24G-PoE+-4SFP+-TAA'],
    ['arubaSwitchJL264A', '2930F-48G-PoE+-4SFP+-TAA'],
    ['arubaSwitchJL559A', '2930F-48G-PoE+-4SFP+-740W-TAA'],
    ['hpSwitchJ4887A', '4104GL'],
    ['arubaSwitchJL253A', '2930F-24G-4SFP+'],
    ['arubaSwitchJL999A', 'JL999A'],
    ['arubaJL999A', 'JL999A'],
    ['arubaUnrelated', 'arubaUnrelated'],
    ['ARUBAJL075A', '3810M-16SFP+'],
  );

  {
    no warnings 'redefine';
    local *SNMP::Info::Layer2::HP::id = sub {
      return '.1.3.6.1.4.1.11.2.3.7.11.27';
    };
    my $translated;
    local *SNMP::translateObj = sub { return $translated; };
    for my $case (@cases) {
      $translated = $case->[0];
      is($info->model(), $case->[1], "$translated resolves to $case->[1]");
    }

    $translated = undef;
    is($info->model(), '.1.3.6.1.4.1.11.2.3.7.11.27',
      'Failed translation returns the original OID');
  }

  {
    no warnings 'redefine';
    local *SNMP::Info::Layer2::HP::id = sub { return; };
    is($info->model(), undef, 'Undefined device ID returns undef');
  }
}

# Instant On switches are not in HP-ICF-OID; sysDescr has the part number.
sub instant_on : Tests(8) {
    my $test = shift;
    my $info = $test->{info};

    $info->clear_cache();
    my $branch = '.1.3.6.1.4.1.11.2.3.7.11';
    my $jl686a
        = 'Aruba Instant On 1930 48G Class4 PoE 4SFP/SFP+ 370W Switch JL686A, '
        . 'InstantOn_1930_1.0.5.0 (139), Linux 4.4.120, U-Boot 2013.01 (V1.0.1.29)';
    my $jl806a
        = 'HPE Networking Instant On Switch 24p Gigabit 2p 10GBT 2p SFP+ 1960 '
        . 'JL806A, InstantOn_1960_3.0.0.0 (12)';

    $info->cache(
        {   _layers      => 6,
            _id          => "$branch.200",
            _description => $jl686a,
            _os_version  => undef,
            _os_version2 => undef,
            store        => {}
        }
    );
    is( $info->device_type(), 'SNMP::Info::Layer2::HP',
        '1930 uses the HP class' );
    is( $info->model(),  'JL686A',  '1930 model from sysDescr' );
    is( $info->os_ver(), '1.0.5.0', '1930 version from sysDescr' );

    $info->{_id}          = "$branch.196";
    $info->{_description} = $jl806a;
    is( $info->model(),  'JL806A',  '1960 model from sysDescr' );
    is( $info->os_ver(), '3.0.0.0', '1960 version from sysDescr' );

    ( my $jl806b = $jl806a ) =~ s/JL806A/JL806B/;
    $info->{_description} = $jl806b;
    is( $info->model(), 'JL806B', 'Part number of a later revision' );

    $info->{_description} = 'Some other switch';
    like( $info->model(), qr/\.196$/,
        'No part number keeps the sysObjectID' );

    $info->{_id}          = "$branch.27";
    $info->{_description} = $jl686a;
    unlike( $info->model(), qr/JL686A/,
        'A known sysObjectID is not overridden' );
}

1;
