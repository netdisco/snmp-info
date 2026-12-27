# Test::SNMP::Info::Layer3::Aruba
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

package Test::SNMP::Info::Layer3::Aruba;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::Aruba;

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
    '_layers' => 72,
    '_description' => 'ArubaOS (MODEL: Aruba7210-US), Version 6.5.3.5 (65355)',

    # ARUBA-MIB::a7210
    '_id'   => '.1.3.6.1.4.1.14823.1.1.32',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub e_class : Tests(6) {
  my $test = shift;

  can_ok($test->{info}, 'e_class');
  $test->{info}->cache({
    '_aruba_ap_model' => 1,
    '_aruba_card_serial' => 1,
    'store' => {
      'aruba_ap_model' => {
        '0.56.23.195.197.122.228' => 'AP-315',
        '56.23.195.197.122.252' => 'AP-315',
      },
      'aruba_card_serial' => { 1 => 'card-one', 23 => 'card-twenty-three' },
    },
  });

  my $classes = $test->{info}->e_class;
  is($classes->{0}, 'chassis', 'Controller retains chassis class');
  is($classes->{1}, 'module', 'Numeric card index retains module class');
  is($classes->{23}, 'module', 'Multi-digit card index retains module class');
  is($classes->{'0.56.23.195.197.122.228'}, 'ap', 'Seven-component AP index is an AP');
  is($classes->{'56.23.195.197.122.252'}, 'ap', 'Six-component AP index is an AP');
}

sub layers : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'layers');
  is($test->{info}->layers(), '00000111', q(Layers returns '00000111'));
}

sub os : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'arubaos', q(Aruba OS returns 'arubaos'));

  $test->{info}->cache({'_id' => '.1.3.6.1.4.1.6486.800.1.1.2.1'});
  is($test->{info}->os(), 'aos-w', q(Alcatel-Lucent retains 'aos-w'));

  $test->{info}->clear_cache();
  is($test->{info}->os(), 'arubaos', q(Missing ID retains the Aruba OS default));
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'aruba', q(Vendor returns 'aruba'));
}

sub model : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'model');
  is($test->{info}->model(), 'a7210', q(Model is expected value));
}

sub os_ver : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'os_ver');
  is($test->{info}->os_ver(), '6.5.3.5', q(OS version is expected value));

  $test->{info}->clear_cache();
  is($test->{info}->os_ver(), undef,
    q(No description returns undef OS version));
}

sub i_vlan_membership__shared_vlan : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  my $ssid  = sub { join '.', length $_[0], map {ord} split //, $_[0] };
  my $bssid = '0.1.2.3.4.5';
  my $rows  = {
    aruba_ap_bssid_ssid => {
      "$bssid.1.0.0.0.0.0.1" => 'Staff', "$bssid.2.0.0.0.0.0.2" => 'Guest',
      "$bssid.3.0.0.0.0.0.3" => 'Staff', "$bssid.3.0.0.0.0.0.4" => 'Guest',
    },
    aruba_ssid_vlan => {
      $ssid->('Staff') . '.10' => 1, $ssid->('Guest') . '.10' => 1,
      $ssid->('Guest') . '.20' => 1,
    },
    aruba_if_vlan_member => {},
  };
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;
  no warnings 'redefine';
  local *SNMP::Info::Layer3::i_vlan_membership = sub { return {} };

  my $members = $info->i_vlan_membership();
  cmp_bag($members->{"$bssid.1"}, [10],
    'i_vlan_membership__vlan_of_two_ssids__is_listed_on_the_first');
  cmp_bag($members->{"$bssid.2"}, [10, 20],
    'i_vlan_membership__vlan_of_two_ssids__is_listed_on_the_second');
  cmp_bag($members->{"$bssid.3"}, [10, 20],
    'i_vlan_membership__radio_with_both_ssids__lists_the_vlan_once');
}

sub i_vlan_membership__controller : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  my $ssid  = sub { join '.', length $_[0], map {ord} split //, $_[0] };
  my $bssid = '0.1.2.3.4.5';
  my $rows  = {
    aruba_ap_bssid_ssid => {
      "$bssid.1.0.0.0.0.0.1" => 'Staff', "$bssid.2.0.0.0.0.0.2" => 'Staff',
      "$bssid.1.0.0.0.0.0.3" => 'Guest', "$bssid.3.0.0.0.0.0.4" => 'Other',
    },
    aruba_ssid_vlan => {
      $ssid->('Staff') . '.10' => 1, $ssid->('Staff') . '.11' => 1,
      $ssid->('Guest') . '.20' => 1, $ssid->('Staff') . '.5000' => 1,
    },
    aruba_if_vlan_member => {'10.3' => 1, '20.3' => 1},
  };
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;
  no warnings 'redefine';
  local *SNMP::Info::Layer3::i_vlan_membership = sub { return {} };

  my $members = $info->i_vlan_membership();
  cmp_bag($members->{3}, [10, 20], 'i_vlan_membership__port__lists_its_vlans');
  cmp_bag($members->{"$bssid.1"}, [10, 11, 20],
    'i_vlan_membership__radio_with_two_ssids__lists_the_vlans_of_both');
  cmp_bag($members->{"$bssid.2"}, [10, 11],
    'i_vlan_membership__radio_with_one_ssid__lists_only_its_vlans');
  ok(!exists $members->{"$bssid.3"},
    'i_vlan_membership__ssid_without_vlans__is_not_listed');
}

sub at_paddr__client_with_two_addresses : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'at_paddr', 'at_netaddr');
  my $client = '2.0.94.0.83.1';
  my $ap     = '2.0.94.0.83.200';
  my $rows   = {
    aruba_user_bssid => {
      "$client.192.0.2.10"    => pack('H*', '02005e0053c8'),
      "$client.198.51.100.20" => pack('H*', '02005e0053c8'),
      '2.0.94.0.83.2.192.0.2.30' => pack('H*', '02005e0053c8'),
    },
    aruba_ap_ip => {$ap => '192.0.2.1', '2.0.94.0.83.201' => '0.0.0.0'},
  };
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;

  my $macs = $info->at_paddr();
  my $ips  = $info->at_netaddr();
  my @pairs
    = map {"$macs->{$_} $ips->{$_}"} grep { $ips->{$_} } keys %{$macs};
  cmp_bag(\@pairs, [
    '02:00:5e:00:53:01 192.0.2.10', '02:00:5e:00:53:01 198.51.100.20',
    '02:00:5e:00:53:02 192.0.2.30', '02:00:5e:00:53:c8 192.0.2.1',
  ], 'at_paddr__client_with_two_addresses__has_a_row_for_each');
  cmp_bag([keys %{$ips}], [grep { $ips->{$_} } keys %{$macs}],
    'at_netaddr__rows__have_the_keys_of_at_paddr');
  is($ips->{'2.0.94.0.83.201'}, undef,
    'at_netaddr__access_point_without_an_address__has_no_row');
}

1;
