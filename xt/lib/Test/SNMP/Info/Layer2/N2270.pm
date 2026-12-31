# Test::SNMP::Info::Layer2::N2270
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

package Test::SNMP::Info::Layer2::N2270;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer2::N2270;

sub setup : Tests(setup) {
  my $test = shift;
  $test->SUPER::setup;

  # Start with a common cache that will serve most tests
  my $cache_data = {
    '_layers'      => 2,
    '_description' => 'Nortel Networks WLAN - Security Switch',

    # SYNOPTICS-ROOT-MIB::sreg-WLANSecuritySwitch2270
    '_id'   => '.1.3.6.1.4.1.45.3.60.1',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub os : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'nortel', q(OS has expected value));
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'nortel', q(Vendor returns 'nortel'));
}

sub model : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'model');
  is($test->{info}->model(), '2270', q(Model has expected value));

  $test->{info}->clear_cache();
  is($test->{info}->model(), undef, q(No product name returns undef model));
}

sub index_factor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'index_factor');
  is($test->{info}->index_factor(), 256, q(Index factor returns 256));
}

sub slot_offset : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'slot_offset');
  is($test->{info}->slot_offset(), 0, q(Slot offset returns 0));
}

# Index shapes, slots, channels and the controller's own two forwarding entries
# as in a walk of a 2270; addresses and names changed.
sub _load_wireless {
  my $info = shift;

  my $ap    = '2.0.0.10.20.128';
  my %store = (
    i_index       => {1 => 1},
    i_description => {1 => 'Unit: 0 Slot: 1 Port: 1 Gigabit - Level 0x50a0001'},
    airespace_apif_slot   => {"$ap.0" => 0, "$ap.1" => 1},
    airespace_apif_ch_num => {"$ap.0" => 'ch56', "$ap.1" => 'ch6'},
    airespace_ap_name     => {$ap     => 'AP-One'},
    airespace_ap_loc      => {$ap     => 'Lobby'},
    airespace_ap_model    => {$ap     => 'AP-2230'},
    airespace_if_name =>
      {'10.109.97.110.97.103.101.109.101.110.116' => 'management'},
    airespace_if_vlan =>
      {'10.109.97.110.97.103.101.109.101.110.116' => 534},
    fw_mac => {
      '2.0.0.0.1.1' => pack('C6', 2, 0, 0, 0, 1, 1),
      '2.0.0.0.1.2' => pack('C6', 2, 0, 0, 0, 1, 2),
    },
    airespace_sta_mac => {
      '2.0.0.0.1.1' => pack('C6', 2, 0, 0, 10, 20, 128),
      '2.0.0.0.1.2' => pack('C6', 2, 0, 0, 10, 20, 128),
    },
    airespace_sta_slot => {'2.0.0.0.1.1' => 0, '2.0.0.0.1.2' => 1},
    qb_fw_port         => {'1.2.0.0.10.30.1' => 1, '1.2.0.0.10.30.2' => 1},
    qb_fw_mac          => {
      '1.2.0.0.10.30.1' => pack('C6', 2, 0, 0, 10, 30, 1),
      '1.2.0.0.10.30.2' => pack('C6', 2, 0, 0, 10, 30, 2),
    },
  );
  $info->cache({
    (map { ("_$_" => 1) } keys %store),
    '_layers'           => 2,
    '_description'      => 'Nortel Networks WLAN - Security Switch',
    '_id'               => '.1.3.6.1.4.1.45.3.60.1',
    '_airespace_serial' => 'SERIAL0001',
    'store'             => \%store,
  });
  return $info;
}

sub interfaces : Tests(1) {
  my $info = _load_wireless(shift->{info});

  is_deeply(
    $info->interfaces(),
    {
      1                   => '1.1',
      '2.0.0.10.20.128.0' => '02:00:00:0a:14:80.0',
      '2.0.0.10.20.128.1' => '02:00:00:0a:14:80.1',
      '10.109.97.110.97.103.101.109.101.110.116' => 'management',
    },
    'interfaces__two_radios_on_one_ap__each_has_its_own_name'
  );
}

sub fw_mac : Tests(1) {
  my $info = _load_wireless(shift->{info});

  is_deeply(
    $info->fw_mac(),
    {'2.0.0.0.1.1' => '02:00:00:00:01:01', '2.0.0.0.1.2' => '02:00:00:00:01:02'},
    'fw_mac__associated_clients__returned'
  );
}

sub fw_port : Tests(3) {
  my $info = _load_wireless(shift->{info});

  my $fw_port    = $info->fw_port();
  my $bp_index   = $info->bp_index();
  my $interfaces = $info->interfaces();
  my $channels   = $info->i_80211channel();
  my %port_of    = map { ($_ => $bp_index->{$fw_port->{$_}} // '') } keys %$fw_port;

  is_deeply(
    {map { ($_ => $interfaces->{$port_of{$_}}) } keys %port_of},
    {'2.0.0.0.1.1' => '02:00:00:0a:14:80.0', '2.0.0.0.1.2' => '02:00:00:0a:14:80.1'},
    'fw_port__associated_clients__on_their_radio'
  );
  is($channels->{$port_of{'2.0.0.0.1.1'}},
    56, 'fw_port__client_on_slot_0__port_has_a_channel');
  is($channels->{$port_of{'2.0.0.0.1.2'}},
    6, 'fw_port__client_on_slot_1__port_has_a_channel');
}

sub inventory : Tests(3) {
  my $info = _load_wireless(shift->{info});

  is($info->serial(), 'SERIAL0001', 'serial__inventory_serial__returned');
  is_deeply(
    $info->i_vlan(),
    {'10.109.97.110.97.103.101.109.101.110.116' => 534},
    'i_vlan__controller_interface__has_its_vlan'
  );
  is_deeply($info->e_class(), {1 => 'chassis', '2.0.0.10.20.128' => 'ap'},
    'e_class__one_ap__is_an_entity_beside_the_chassis');
}

1;
