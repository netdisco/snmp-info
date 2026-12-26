# Test::SNMP::Info::Layer3::AlteonAD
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

package Test::SNMP::Info::Layer3::AlteonAD;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::AlteonAD;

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
    '_layers' => 78,

    # This is made up as no snmpwalk of device
    '_description' => 'Alteon 184',

    # ALTEON-ROOT-MIB::aceswitch184
    '_id'   => '.1.3.6.1.4.1.1872.1.9',
    '_new_sw_ver' => '10.2.3.4',
    '_old_sw_ver' => '10.1.1.1',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub os : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'alteon', q(OS returns 'alteon'));
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'radware', q(Vendor returns 'radware'));
}

sub model : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'model');
  is($test->{info}->model(), '184', q(Model is expected value));
}

sub os_ver : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'os_ver');
  is($test->{info}->os_ver(), '10.2.3.4', q(New OS version is expected value));

  $test->{info}{_new_sw_ver} = undef;
  is($test->{info}->os_ver(), '10.1.1.1', q(Old OS version is expected value));

  $test->{info}->clear_cache();
  is($test->{info}->os_ver(), undef,
    q(No description returns undef OS version));
}

sub i_vlan_membership : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'i_vlan_membership');
  my $rows = {old_vlan_ports => {
    10 => pack('B*', '01100000'), 20 => pack('B*', '01000000'),
    30 => "\xFF" x 4097,
  }};
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;
  $info->{_new_ip_max} = 256;

  my $members = $info->i_vlan_membership();
  cmp_bag($members->{257}, [10, 20], 'i_vlan_membership__port_in_two_vlans');
  cmp_deeply([sort keys %{$members}],
    [257, 258], 'i_vlan_membership__oversized_list__is_not_read');
}

1;
