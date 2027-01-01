# Test::SNMP::Info::Layer3::Meraki
#
# Copyright (c) 2024 SNMP::Info Developers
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

package Test::SNMP::Info::Layer3::Meraki;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::Meraki;

sub setup : Tests(setup) {
  my $test = shift;
  $test->SUPER::setup;

  # Start with a common cache that will serve most tests
  my $cache_data = {
    '_layers' => 6,

    # No MIB to resolve, just use enterprise ID
    '_id'   => '.1.3.6.1.4.1.29671',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub layers : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'layers' );
    is( $test->{info}->layers(), '00000110', q(Layers returns '00000110') );
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'cisco meraki',
    q(Vendor returns 'cisco meraki'));
}

sub model : Tests(9) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'model');

  my $model_for = sub {
    my ($descr, $id) = @_;
    $info->clear_cache();
    $info->cache({'_description' => $descr, '_id' => $id});
    return $info->model();
  };

  is($model_for->(
      'Meraki MS120-8FP Cloud Managed PoE Switch',
      '.1.3.6.1.4.1.29671.2.340'
    ),
    'MS120-8FP',
    q(model__switch_sysdescr__returns_model_token));
  is($model_for->(
      'Meraki MR36 Cloud Managed Indoor AP', '.1.3.6.1.4.1.29671.2.37'
    ),
    'MR36',
    q(model__ap_sysdescr__returns_model_token));
  is($model_for->(
      '=Meraki MR28 Cloud Managed AP', '.1.3.6.1.4.1.29671.2.28'
    ),
    'MR28',
    q(model__sysdescr_with_leading_equals__returns_model_token));
  is($model_for->(
      'Meraki Cloud Managed 802.11n AP', '.1.3.6.1.4.1.29671.2.37'
    ),
    'MR36',
    q(model__generic_sysdescr__maps_product_oid));
  is($model_for->(undef, '.1.3.6.1.4.1.29671.2.388'),
    'C9300', q(model__cloud_managed_c9300_oid__returns_C9300));
  is($model_for->(undef, '.1.3.6.1.4.1.29671.2.102'),
    'MX80', q(model__legacy_mx80_oid__returns_MX80));
  like($model_for->(undef, '.1.3.6.1.4.1.29671.2.99999'),
    qr/29671[.]2[.]99999$/,
    q(model__unmapped_oid__falls_back_to_inherited_model));

  $info->clear_cache();
  is($info->model(), undef, q(model__no_data__returns_undef));
}

sub serial1 : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'serial1');

  # entity_derived_serial makes a partial fetch of e_serial, which
  # bypasses the cache, so the serial comes from the mocked session.
  $info->cache({
    '_e_parent' => 1,
    '_e_class'  => 1,
    'store'     => {
      'e_parent' => {2000 => 0},
      'e_class'  => {2000 => 'chassis'},
    },
  });
  $info->{sess}{Data}
    = {'ENTITY-MIB::entPhysicalSerialNum' => {2000 => 'Q2AB-CDEF-GHIJ'}};
  is($info->serial1(), 'Q2AB-CDEF-GHIJ',
    q(serial1__entity_chassis_serial__returns_it));

  $info->clear_cache();
  $info->{sess}{Data} = {};
  is($info->serial1(), undef, q(serial1__no_entity_serial__returns_undef));
}

# A phone on an MS150 port: cdpCacheTable is served, cdpGlobalRun is not
sub c_ip__cdp_neighbor__is_listed : Tests(6) {
  my $test = shift;
  my $info = $test->{info};

  $info->cache({
    '_cdp_run' => undef, '_lldp_sys_cap' => undef,
    '_cdp_addr' => 1, '_cdp_proto' => 1, '_cdp_dev_id' => 1,
    '_cdp_dev_port' => 1, '_cdp_platform' => 1,
    'store' => {
      'cdp_addr'     => {'2.0' => pack('C4', 192, 0, 2, 118)},
      'cdp_proto'    => {'2.0' => 'ip'},
      'cdp_dev_id'   => {'2.0' => 'SEP02005E100036'},
      'cdp_dev_port' => {'2.0' => 'SW PORT'},
      'cdp_platform' => {'2.0' => 'Cisco IP Phone 7841'},
    },
  });
  cmp_deeply($info->has_topo(), ['cdp'], q(CDP is the protocol in use));
  cmp_deeply($info->c_ip(), {'2.0' => '192.0.2.118'}, q(Address));
  cmp_deeply($info->c_if(), {'2.0' => 2}, q(Local port));
  cmp_deeply($info->c_id(), {'2.0' => 'SEP02005E100036'}, q(Device ID));
  cmp_deeply($info->c_port(), {'2.0' => 'SW PORT'}, q(Remote port));
  cmp_deeply($info->c_platform(), {'2.0' => 'Cisco IP Phone 7841'},
    q(Platform));
}

sub has_topo__no_cdp_rows__returns_undef : Tests(1) {
  my $test = shift;

  is($test->{info}->has_topo(), undef, q(No protocol without neighbors));
}

# IEEE802dot11-MIB rows as an MR36 serves them: from 10 up, 15 for each radio
# in order, whether or not the SSID slot is in use. The BSSID is text.
sub _prime_radios {
  my ($test, @channels) = @_;

  my (%descr, %channel, %ssid, %bssid);
  $descr{1} = 'wired0';
  foreach my $radio (0 .. $#channels) {
    $descr{$radio + 2} = "apr$radio";
    foreach my $slot (0 .. 14) {
      my $row = 10 + 15 * $radio + $slot;
      $channel{$row} = $channels[$radio];
      $ssid{$row}    = '';
      $bssid{$row}   = sprintf '02:00:5E:%02X:%02X:0C', $radio, $slot;
    }
    $ssid{11 + 15 * $radio} = 'Staff';
    $ssid{15 + 15 * $radio} = 'Guest';
  }
  $test->{info}->clear_cache();
  $test->{info}->cache({
    '_i_description' => 1, '_meraki_channel' => 1,
    '_meraki_ssid'   => 1, '_meraki_bssid'   => 1,
    'store' => {
      'i_description'  => \%descr,
      'meraki_channel' => \%channel,
      'meraki_ssid'    => \%ssid,
      'meraki_bssid'   => \%bssid,
    },
  });
  return $test->{info};
}

sub i_80211channel : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'i_80211channel');
  my $info = $test->_prime_radios(11, 108);
  cmp_deeply($info->i_80211channel(), {2 => 11, 3 => 108},
    q(One channel for each radio port));
  cmp_deeply($info->i_80211channel(3), {3 => 108}, q(A partial gives one));

  $info = $test->_prime_radios(1, 44, 5);
  cmp_deeply($info->i_80211channel(), {2 => 1, 3 => 44, 4 => 5},
    q(Three radios));

  $info = $test->_prime_radios(11, 0);
  cmp_deeply($info->i_80211channel(), {2 => 11}, q(No channel 0));
}

sub i_ssidlist : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'i_ssidlist');
  my $info = $test->_prime_radios(11, 108);
  cmp_deeply($info->i_ssidlist(),
    {'2.2' => 'Staff', '2.6' => 'Guest', '3.2' => 'Staff', '3.6' => 'Guest'},
    q(SSIDs in use, on the radio that serves them));
  cmp_deeply($info->i_ssidlist(3), {'3.2' => 'Staff', '3.6' => 'Guest'},
    q(A partial gives one radio));
}

sub i_ssidmac : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'i_ssidmac');
  my $info = $test->_prime_radios(11, 108);
  my $expected = {
    '2.2' => '02:00:5e:00:01:0c', '2.6' => '02:00:5e:00:05:0c',
    '3.2' => '02:00:5e:01:01:0c', '3.6' => '02:00:5e:01:05:0c',
  };
  cmp_deeply($info->i_ssidmac(), $expected, q(BSSIDs served as text));

  my $bssid = $info->{store}{meraki_bssid};
  $_ = pack 'H*', join '', split /:/ foreach values %$bssid;
  cmp_deeply($info->i_ssidmac(), $expected, q(BSSIDs served as octets));
}

# The rows do not name their radio, so any other layout is left out
sub i_ssidlist__unknown_layout__returns_nothing : Tests(8) {
  my $test = shift;

  my %break = (
    'A row is missing' => sub { delete $_[0]{meraki_channel}{24} },
    'A block spans two channels' =>
      sub { $_[0]{meraki_channel}{24} = 108 },
    'Rows start elsewhere' => sub {
      my $rows = $_[0]{meraki_channel};
      $rows->{40} = delete $rows->{10};
    },
    'No radio ports' => sub { $_[0]{i_description} = {1 => 'Port 1'} },
  );
  foreach my $name (sort keys %break) {
    my $info = $test->_prime_radios(11, 108);
    $break{$name}->($info->{store});
    cmp_deeply($info->i_ssidlist(),     {}, "$name: SSIDs");
    cmp_deeply($info->i_80211channel(), {}, "$name: channels");
  }
}

1;
