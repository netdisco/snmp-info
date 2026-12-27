# Test::SNMP::Info::Layer7::CiscoIPS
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

package Test::SNMP::Info::Layer7::CiscoIPS;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer7::CiscoIPS;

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
    '_description' => 'Linux CISCO-IPS 2.4.30-IDS-smp-bigphys #2 SMP ',

    # This doesn't fully resolve, suspect to use this as match in device_type()
    # CISCO-SMI::ciscoProducts.1545
    '_id'   => '.1.3.6.1.4.1.9.1.1545',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub _sensor {
  my ($test, $serial, $descr) = @_;

  my $info = $test->class->new(
    'AutoSpecify' => 0,
    'Session'     => $test->mock_session,
  );
  $info->cache({
    map({("_$_" => 1)} qw(e_id e_name e_model e_serial e_descr)),
    'store' => {
      'e_id'     => {1 => 1, 2 => 2},
      'e_name'   => {1 => 'Chassis', 2 => 'Module'},
      'e_model'  => {1 => 'ASA5525', 2 => 'ASA5525-IPS'},
      'e_serial' => {1 => 'CHASSIS', 2 => $serial},
      'e_descr'  => {1 => 'Chassis', 2 => $descr},
    },
  });
  return $info;
}

sub identity : Tests(9) {
  my $test = shift;

  my $descr  = 'ASA 5525-X IPS Security Services Processor';
  my $first  = $test->_sensor('SERIAL1', $descr);
  my $second = $test->_sensor('SERIAL2', 'ASA 5545-X IPS');

  is($first->serial(),  'SERIAL1', 'serial__first_device__is_its_own');
  is($second->serial(), 'SERIAL2', 'serial__second_device__is_its_own');
  is($first->model(), 'ASA-5525-X-IPS', 'model__first_device__is_its_own');
  is($second->model(), 'ASA-5545-X-IPS', 'model__second_device__is_its_own');
  is($first->sysdescr(), $descr, 'sysdescr__after_model__is_unchanged');
  is($second->sysdescr(), 'ASA 5545-X IPS',
    'sysdescr__second_device__is_its_own');

  $test->{info}->clear_cache();
  is($test->{info}->serial(), undef, 'serial__no_ips_module__is_undef');
  is($test->{info}->model(),  undef, 'model__no_ips_module__is_undef');

  $first->clear_cache();
  is($first->serial(), undef, 'serial__after_clear_cache__is_read_again');
}

1;
