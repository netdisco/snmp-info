# Test::SNMP::Info::CiscoVTP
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

package Test::SNMP::Info::CiscoVTP;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::CiscoVTP;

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
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub i_vlan_membership : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  my $vlans = sub {
    my %on = map { $_ => 1 } @_;
    return pack 'B*', join '', map { $on{$_} ? 1 : 0 } 0 .. 1023;
  };
  my $rows = {
    vtp_trunk_vlans    => {5 => $vlans->(1, 10, 1023), 6 => $vlans->(10)},
    vtp_trunk_vlans_2k => {5 => $vlans->(0, 976)},
    vtp_trunk_vlans_4k => {5 => $vlans->(1022) . "\xFF" x 2000},
    vtp_trunk_vlans_3k => {},
    vtp_trunk_dyn_stat => {5 => 'trunking', 6 => 'notTrunking'},
    vtp_trunk_dyn      => {},
    v_state            => {
      map({ ("1.$_" => 'operational') }
        1, 10, 20, 1023, 1024, 2000, 4094, 5000, 70_000),
      '1.30' => 'suspended',
    },
  };
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;
  no warnings 'redefine';
  local *SNMP::Info::CiscoVTP::i_vlan2      = sub { return {6 => 10} };
  local *SNMP::Info::CiscoVTP::i_voice_vlan = sub { return {6 => 20} };

  my $members = $info->i_vlan_membership();
  cmp_bag($members->{5}, [1, 10, 1023, 1024, 2000, 4094],
    'i_vlan_membership__trunk__lists_operational_vlans_to_4094');
  cmp_bag($members->{6}, [10, 20],
    'i_vlan_membership__access_port__lists_access_and_voice_vlans');
}

1;
