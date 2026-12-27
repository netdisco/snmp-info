# Test::SNMP::Info::Layer3::C1300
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

package Test::SNMP::Info::Layer3::C1300;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::C1300;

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
  my $d_string = 'Catalyst 1300 Series Managed Switch, 48-port GE, 4x10G SFP+ (C1300-48T-4X)';
  my $cache_data = {
    '_layers' => 4,
    '_description' => $d_string,

    '_id'   => '.1.3.6.1.4.1.9.1.3242',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub device_type : Tests(5) {
  my $test = shift;

  is($test->{info}->device_type(),
    'SNMP::Info::Layer3::C1300', 'Catalyst 1300 selects the C1300 class');

  my @cases = (
    [ 'Catalyst 1200 Series Smart Switch, 48-port GE, PoE, 4x10G SFP+ (C1200-48P-4X)',
      '.1.3.6.1.4.1.9.1.3225', 'SNMP::Info::Layer3::C1300', 'Catalyst 1200' ],
    [ 'Catalyst 1300X Series Managed Switch, 24GE+4SFP28,PoE',
      '.1.3.6.1.4.1.9.1.3413', 'SNMP::Info::Layer3::C1300', 'Catalyst 1300X' ],
    [ 'Cisco IOS Software, Catalyst 1300 Series Managed Switch look-alike',
      '.1.3.6.1.4.1.9.1.3242', 'SNMP::Info::Layer3::CiscoSwitch',
      'A description that only contains the series name' ],
    [ 'Catalyst 1000 Series Managed Switch',
      '.1.3.6.1.4.1.9.1.3242', 'SNMP::Info::Layer3::CiscoSwitch',
      'Another Catalyst series' ],
  );
  foreach my $case (@cases) {
    my ($descr, $id, $class, $name) = @$case;
    $test->{info}->clear_cache();
    $test->{info}->cache(
      {'_layers' => 6, '_description' => $descr, '_id' => $id, 'store' => {}});
    is($test->{info}->device_type(), $class, "$name selects $class");
  }
}

sub os : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'ros', q(OS returns 'ros'));
}

sub vendor : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'vendor');
  is($test->{info}->vendor(), 'Cisco', q(Vendor returns 'Cisco'));
}

sub model : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'model');
  is($test->{info}->model(), 'C130048T4X',
    q(Model comes from sysObjectID without entity data));

  my %entity = (
    '_e_parent' => 1, '_e_class' => 1, '_e_model' => 1,
    'store' => {
      'e_parent' => {67109120 => 0, 67109121 => 67109120},
      'e_class'  => {67109120 => 'chassis', 67109121 => 'module'},
      'e_model'  => {67109120 => 'C1300-48T-4X', 67109121 => 'SFP-10G'},
    },
  );
  $test->{info}->cache(\%entity);
  is($test->{info}->model(), 'C1300-48T-4X',
    q(Model is the chassis model name));

  $entity{store}{e_model}{67109120} = '';
  $test->{info}->cache(\%entity);
  is($test->{info}->model(), 'C130048T4X',
    q(Empty chassis model name falls back to sysObjectID));
}

sub os_ver : Tests(6) {
  my $test = shift;

  can_ok($test->{info}, 'os_ver');
  my @cases = (
    [ { 67109120 => 0 }, { 67109120 => 'chassis' },
      { 67109120 => '4.1.7.26' }, '4.1.7.26',
      'Reported C1300 software version is returned' ],
    [ { 42 => 0 }, { 42 => 'chassis' }, { 42 => '4.1.7.26' },
      '4.1.7.26', 'Chassis index is not hardcoded' ],
    [ { 1 => 42, 42 => 0 }, { 1 => 'module', 42 => 'chassis' },
      { 1 => '2.0.17', 42 => '4.1.7.26' }, '4.1.7.26',
      'Child module version does not override the chassis version' ],
    [ { 42 => 0 }, { 42 => 'chassis' }, { 42 => '' }, undef,
      'Empty software version returns undef' ],
    [ {}, {}, {}, undef, 'Missing entity data returns undef' ],
  );

  foreach my $case (@cases) {
    my ($parents, $classes, $versions, $expected, $name) = @$case;
    $test->{info}->clear_cache();
    $test->{info}->cache({
      '_e_parent' => 1, '_e_class' => 1, '_e_swver' => 1,
      'store' => {
        'e_parent' => $parents, 'e_class' => $classes,
        'e_swver' => $versions,
      },
    });
    # The helper fetches software revisions by entity index via the session.
    $test->{info}{sess}{Data} = {
      'ENTITY-MIB::entPhysicalSoftwareRev' => $versions,
    };
    is($test->{info}->os_ver(), $expected, $name);
  }
}

1;
