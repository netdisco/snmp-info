# Test::SNMP::Info::Airespace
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
# THIS SOFTWARE IS PROVIDED BY THE COPYRSNMP::Info::AdslLineIGHT HOLDERS AND CONTRIBUTORS "AS IS"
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

package Test::SNMP::Info::Airespace;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Airespace;

# Remove this startup override once we have full method coverage
sub startup : Tests(startup => 1) {
  my $test = shift;
  $test->SUPER::startup();

  $test->todo_methods(1);
}

sub setup : Tests(setup) {
  my $test = shift;
  $test->SUPER::setup();

  # Start with a common cache that will serve most tests
  # ieee8023adLag example from Cisco 65xx VSS snmpwalk
  my $cache_data = {
    '_airespace_serial'     => 'ABC1234567D',
    '_i_index'              => 1,
    '_i_name'               => 1,
    '_i_description'        => 1,
    '_i_type'               => 1,
    '_i_up'                 => 1,
    '_airespace_apif_slot'  => 1,
    '_airespace_if_name'    => 1,
    '_airespace_ap_name'    => 1,
    '_airespace_ap_loc'     => 1,
    '_airespace_apif_type'  => 1,
    '_airespace_if_type'    => 1,
    '_airespace_apif'       => 1,
    '_airespace_apif_admin' => 1,
    'store'                 => {
      'i_index' => {'1' => 1,},
      'i_name'  => {'1' => 'Unit - 0 Slot - 1 Port - 1',},
      'i_description' =>
        {'1' => 'Unit: 0 Slot: 1 Port: 1 Gigabit - Level 0x50a0001',},
      'i_type' => {'1' => 'ethernetCsmacd',},
      'i_up'   => {'1' => 'up',},
      'airespace_apif_slot' =>
        {'0.11.133.20.89.48.0' => 0, '0.11.133.20.89.48.1' => 1,},
      'airespace_if_name' => {
        '10.109.97.110.97.103.101.109.101.110.116' => 'management',
        '9.115.116.118.45.100.104.99.112.97'       => 'ssid-int',
      },
      'airespace_ap_name' => {'0.11.133.20.89.48' => 'My AP Name',},
      'airespace_ap_loc'  => {'0.11.133.20.89.48' => 'My AP location',},
      'airespace_apif_type' =>
        {'0.11.133.20.89.48.0' => 'dot11a', '0.11.133.20.89.48.1' => 'dot11b',},
      'airespace_if_type' => {
        '10.109.97.110.97.103.101.109.101.110.116' => 'static',
        '9.115.116.118.45.100.104.99.112.97'       => 'dynamic',
      },
      'airespace_apif' =>
        {'0.11.133.20.89.48.0' => 'up', '0.11.133.20.89.48.1' => 'down',},
      'airespace_apif_admin' => {
        '0.11.133.20.89.48.0' => 'enable',
        '0.11.133.20.89.48.1' => 'disable',
      },
    }
  };
  $test->{info}->cache($cache_data);
}

sub i_ssidlist : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'i_ssidlist');

  my @leaves = qw(airespace_apif_oride airespace_ess_ssid
    airespace_ess_radio_pol airespace_ess_status);
  $info->{"_$_"} = 1 foreach @leaves;
  my $store = $info->{store};
  $store->{airespace_apif_oride} = {'1.0' => 'disable', '1.1' => 'disable'};
  $store->{airespace_apif_type}  = {'1.0' => 'dot11a', '1.1' => 'dot11b'};
  $store->{airespace_ess_ssid}   = {1 => 'Staff', 2 => 'Guest', 3 => 'Off'};
  $store->{airespace_ess_radio_pol} = {1 => 'dot11a', 2 => 'all', 3 => 'all'};
  $store->{airespace_ess_status}
    = {1 => 'enable', 2 => 'enable', 3 => 'disable'};
  my $expected = {
    '1.0.1' => 'Staff', '1.0.2' => 'Guest', '1.1.2' => 'Guest',
  };
  cmp_deeply($info->i_ssidlist(), $expected,
    'i_ssidlist__no_override__lists_ssids_the_radio_policy_allows');

  $store->{airespace_apif_type}{'1.1'} = 'dot11(';
  cmp_deeply(scalar(eval { $info->i_ssidlist() }), $expected,
    'i_ssidlist__punctuation_in_radio_type__is_plain_text');
}

sub layers : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'layers');
  is($test->{info}->layers(), '00000111', q(Layers returns '00000111'));
}

sub serial : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'serial');
  is($test->{info}->serial(), 'ABC1234567D', q(Serial returns expected value));
}

sub i_index : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'i_index');

  my $expected = {
    '1'                                        => 1,
    '0.11.133.20.89.48.0'                      => '00:0b:85:14:59:30.0',
    '0.11.133.20.89.48.1'                      => '00:0b:85:14:59:30.1',
    '10.109.97.110.97.103.101.109.101.110.116' => 'management',
    '9.115.116.118.45.100.104.99.112.97'       => 'ssid-int',
  };

  cmp_deeply($test->{info}->i_index(),
    $expected, q(Interface indices have expected values));
}

sub interfaces : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'interfaces');

  my $expected = {
    '1'                                        => '1.1',
    '0.11.133.20.89.48.0'                      => '00:0b:85:14:59:30.0',
    '0.11.133.20.89.48.1'                      => '00:0b:85:14:59:30.1',
    '10.109.97.110.97.103.101.109.101.110.116' => 'management',
    '9.115.116.118.45.100.104.99.112.97'       => 'ssid-int',
  };

  cmp_deeply($test->{info}->interfaces(),
    $expected, q(Interfaces have expected values));
}

sub i_name : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'i_name');

  my $expected = {
    '1'                                        => 'Unit - 0 Slot - 1 Port - 1',
    '0.11.133.20.89.48.0'                      => 'My AP Name',
    '0.11.133.20.89.48.1'                      => 'My AP Name',
    '10.109.97.110.97.103.101.109.101.110.116' => 'management',
    '9.115.116.118.45.100.104.99.112.97'       => 'ssid-int',
  };

  cmp_deeply($test->{info}->i_name(),
    $expected, q(Interface names have expected values));
}

sub i_description : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'i_description');

  my $expected = {
    '1' => 'Unit: 0 Slot: 1 Port: 1 Gigabit - Level 0x50a0001',
    '0.11.133.20.89.48.0'                      => 'My AP location',
    '0.11.133.20.89.48.1'                      => 'My AP location',
    '10.109.97.110.97.103.101.109.101.110.116' => 'management',
    '9.115.116.118.45.100.104.99.112.97'       => 'ssid-int',
  };

  cmp_deeply($test->{info}->i_description(),
    $expected, q(Interface descriptions have expected values));
}

sub i_type : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'i_type');

  my $expected = {
    '1'                                        => 'ethernetCsmacd',
    '0.11.133.20.89.48.0'                      => 'dot11a',
    '0.11.133.20.89.48.1'                      => 'dot11b',
    '10.109.97.110.97.103.101.109.101.110.116' => 'static',
    '9.115.116.118.45.100.104.99.112.97'       => 'dynamic',
  };

  cmp_deeply($test->{info}->i_type(),
    $expected, q(Interface types have expected values));
}

sub i_up : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'i_up');

  my $expected = {
    '1'                   => 'up',
    '0.11.133.20.89.48.0' => 'up',
    '0.11.133.20.89.48.1' => 'down',
  };

  cmp_deeply($test->{info}->i_up(),
    $expected, q(Interface types have expected values));
}

sub i_up_admin : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'i_up_admin');

  my $expected = {
    '1'                   => 'up',
    '0.11.133.20.89.48.0' => 'enable',
    '0.11.133.20.89.48.1' => 'disable',
  };

  cmp_deeply($test->{info}->i_up_admin(),
    $expected, q(Interface types have expected values));
}

sub _cache_mobile_stations {
  my $test = shift;

  # bsnMobileStationTable is indexed by client MAC; the management client
  # reports VLAN 0 and one client has no interface name
  $test->{info}->cache({
    '_airespace_sta_vlan' => 1,
    '_airespace_sta_if'   => 1,
    'store'               => {
      'airespace_sta_vlan' => {
        '0.19.2.214.36.82' => 422,
        '0.19.2.214.36.83' => 422,
        '0.19.2.214.36.84' => 422,
        '0.19.2.214.36.85' => 425,
        '0.19.2.214.36.86' => 425,
        '0.19.2.214.36.87' => 0,
      },
      'airespace_sta_if' => {
        '0.19.2.214.36.82' => 'stv-dhcpa',
        '0.19.2.214.36.83' => 'stv-dhcpa',
        '0.19.2.214.36.84' => 'stv-other',
        '0.19.2.214.36.85' => 'stv-guest',
        '0.19.2.214.36.86' => ' ',
        '0.19.2.214.36.87' => 'management',
      },
    },
  });
}

sub qb_fw_vlan : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'qb_fw_vlan');
  $test->_cache_mobile_stations;

  my $expected = {
    '0.19.2.214.36.82' => 422,
    '0.19.2.214.36.83' => 422,
    '0.19.2.214.36.84' => 422,
    '0.19.2.214.36.85' => 425,
    '0.19.2.214.36.86' => 425,
  };

  cmp_deeply($test->{info}->qb_fw_vlan(),
    $expected, q(Client VLANs are keyed like fw_mac and omit VLAN 0));
}

sub airespace_vlan_names : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'airespace_vlan_names');
  $test->_cache_mobile_stations;

  cmp_deeply($test->{info}->airespace_vlan_names(),
    {422 => 'stv-dhcpa', 425 => 'stv-guest'},
    q(Most reported name wins, blank names and VLAN 0 are skipped));

  $test->{info}->clear_cache();
  $test->{info}->cache({
    '_airespace_sta_vlan' => 1,
    '_airespace_sta_if'   => 1,
    'store'               => {
      'airespace_sta_vlan' => {'0.1.2.3.4.5' => 10, '0.1.2.3.4.6' => 10},
      'airespace_sta_if'   =>
        {'0.1.2.3.4.5' => 'zulu', '0.1.2.3.4.6' => 'alpha'},
    },
  });
  cmp_deeply($test->{info}->airespace_vlan_names(),
    {10 => 'alpha'}, q(A tie between names goes to the one sorting first));
}

# Three WLANs on both radios of AP 00:0b:85:14:59:30, slot 0 802.11a and
# slot 1 802.11b. Expected BSSIDs follow the Cisco knowledge base article
# "A different MAC address is shown than the actual MAC address of the AP"
# (community.cisco.com ta-p/3131579, formerly DOC-2935).
sub _cache_wlans {
  my ($test, $ios_version) = @_;

  $test->{info}->cache({
    '_airespace_apif_oride'    => 1,
    '_airespace_apif_type'     => 1,
    '_airespace_ess_ssid'      => 1,
    '_airespace_ess_status'    => 1,
    '_airespace_ess_radio_pol' => 1,
    '_airespace_oride_ssid'    => 1,
    '_bsnAPIOSVersion'         => 1,
    'store'                    => {
      'airespace_apif_oride' => {
        '0.11.133.20.89.48.0' => 'disable',
        '0.11.133.20.89.48.1' => 'disable',
      },
      'airespace_apif_type' =>
        {'0.11.133.20.89.48.0' => 'dot11a', '0.11.133.20.89.48.1' => 'dot11b',},
      'airespace_ess_ssid'   => {1 => 'Data', 2 => 'guest', 3 => 'voice'},
      'airespace_ess_status' => {1 => 'enable', 2 => 'enable', 3 => 'enable'},
      'airespace_ess_radio_pol' => {1 => 'all', 2 => 'all', 3 => 'all'},
      'airespace_oride_ssid'    => {},
      'bsnAPIOSVersion'         => {'0.11.133.20.89.48' => $ios_version},
    },
  });
}

sub i_ssidmac : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'i_ssidmac');

  $test->_cache_wlans('');
  my $bssids = $test->{info}->i_ssidmac();
  cmp_deeply(
    [map { $bssids->{"0.11.133.20.89.48.1.$_"} } 1 .. 3],
    ['00:0b:85:14:59:3f', '00:0b:85:14:59:3e', '00:0b:85:14:59:3d'],
    'i_ssidmac__vxworks_2_4ghz__counts_down_from_base_plus_15');
  cmp_deeply(
    [map { $bssids->{"0.11.133.20.89.48.0.$_"} } 1 .. 3],
    ['00:0b:85:14:59:30', '00:0b:85:14:59:31', '00:0b:85:14:59:32'],
    'i_ssidmac__vxworks_5ghz__counts_up_from_base');

  $test->_cache_wlans('15.3.3-JF15');
  $bssids = $test->{info}->i_ssidmac();
  cmp_deeply(
    [map { $bssids->{"0.11.133.20.89.48.1.$_"} } 1 .. 3],
    ['00:0b:85:14:59:30', '00:0b:85:14:59:31', '00:0b:85:14:59:32'],
    'i_ssidmac__ios_2_4ghz__counts_up_from_base');
  cmp_deeply(
    [map { $bssids->{"0.11.133.20.89.48.0.$_"} } 1 .. 3],
    ['00:0b:85:14:59:3f', '00:0b:85:14:59:3e', '00:0b:85:14:59:3d'],
    'i_ssidmac__ios_5ghz__counts_down_from_base_plus_15');
}

1;
