# Test::SNMP::Info::Layer3::BayRS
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

package Test::SNMP::Info::Layer3::BayRS;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::BayRS;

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
    '_layers' => 4,

    # This is made up as no snmpwalk of device
    '_description' => 'Image: rev/15.7.1.0',

    # Wellfleet-COMMON-MIB::wfHwBln
    '_id'   => '.1.3.6.1.4.1.18.3.1.5.16640',
    '_bp_id' => 'frerbln',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub os : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'bayrs', q(OS returns 'bayrs'));
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'avaya', q(Vendor returns 'avaya'));
}

sub model : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'model');
  is($test->{info}->model(), 'BLN-2', q(Model is expected value));

  $test->{info}->clear_cache();
  is($test->{info}->model(), undef, q(No description returns undef model));
}

sub i_vlan__tagged_ports : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  my $rows = {
    wf_csmacd_cct  => {1 => 11, 2 => 12, 3 => 13},
    wf_csmacd_mtu  => {1 => 1600, 2 => 1600, 3 => 1518},
    wf_csmacd_line => {1 => 101, 2 => 102, 3 => 101},
    wf_vlan_port   => {a => 101, b => 101, c => 101, d => 103, e => 101},
    wf_global_vlan_id => {a => 20, b => 10, c => 10, d => 30, e => 5000},
    wf_local_vlan_id  => {a => 21},
  };
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;

  my $vlans = $info->i_vlan();
  is($vlans->{11}, '10,20', 'i_vlan__tagged_port__lists_each_vlan_once');
  cmp_deeply($vlans, {11 => ignore(), 12 => '', 21 => 20},
    'i_vlan__other_rows__are_as_before');
}

sub os_ver : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'os_ver');
  is($test->{info}->os_ver(), '15.7.1.0', q(OS version is expected value));

  $test->{info}->clear_cache();
  is($test->{info}->os_ver(), undef,
    q(No description returns undef OS version));
}

sub root_ip : Tests(5) {
  my $test = shift;
  my $info = $test->{info};

  can_ok($info, 'root_ip');
  my $prime = sub {
    my %rows = @_;
    $info->{"_$_"} = 1 foreach keys %rows;
    $info->{store}{$_} = $rows{$_} foreach grep { ref $rows{$_} } keys %rows;
    $info->{"_$_"} = $rows{$_} foreach grep { !ref $rows{$_} } keys %rows;
  };
  $prime->(ospf_rtr_id => '192.0.2.200');
  my (@sent, $answers);
  no warnings 'redefine';
  local *SNMP::Info::ip_index = sub { return {map { $_ => 0 } 10 .. 40} };
  local *SNMP::Info::ip_table
    = sub { return {map { $_ => "192.0.2.$_" } 10 .. 40} };
  local *SNMP::Info::snmp_connect_ip
    = sub { push @sent, $_[1]; return $_[1] eq $answers };

  $answers = '192.0.2.12';
  is($info->root_ip(), '192.0.2.12', 'root_ip__one_answers__is_returned');

  ($answers, @sent) = ('none');
  is($info->root_ip(), undef, 'root_ip__none_answers__is_undef');
  is(scalar @sent, 10, 'root_ip__none_answers__stops_at_10');

  $info->root_ip_probes(12);
  @sent = ();
  $info->root_ip();
  is(scalar @sent, 12, 'root_ip__limit_raised__is_used');
}

1;
