# Test::SNMP::Info::IEEE802dot11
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

package Test::SNMP::Info::IEEE802dot11;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::IEEE802dot11;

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

sub dot11_cur_tx_pwr_mw : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'dot11_cur_tx_pwr_mw');

  # The power levels are partial fetches, which bypass the cache
  $test->{info}{sess}{Data} = {
    'IEEE802dot11-MIB::dot11TxPowerLevel1' => {1 => 100, 2 => 101, 3 => 102},
    'IEEE802dot11-MIB::dot11TxPowerLevel4' => {1 => 30,  2 => 31,  3 => 32},
    'IEEE802dot11-MIB::dot11TxPowerLevel8' => {1 => 1,   2 => 2,   3 => 3},
  };

  my $cache_data = {
    '_dot11_cur_tx_pwr' => 1,
    'store'             => {'dot11_cur_tx_pwr' => {1 => 1, 2 => 4, 3 => 8}},
  };
  $test->{info}->cache($cache_data);
  cmp_deeply(
    $test->{info}->dot11_cur_tx_pwr_mw(),
    {1 => 100, 2 => 31, 3 => 3},
    q(Each radio returns the power of its current level)
  );

  $cache_data->{store}{dot11_cur_tx_pwr} = {1 => 0, 2 => 9, 3 => 4};
  $test->{info}->cache($cache_data);
  cmp_deeply($test->{info}->dot11_cur_tx_pwr_mw(),
    {3 => 32}, q(Levels outside 1 to 8 are omitted));

  $cache_data->{store}{dot11_cur_tx_pwr}
    = {1 => '4 dBm', 2 => '4.5', 3 => 1};
  $test->{info}->cache($cache_data);
  cmp_deeply($test->{info}->dot11_cur_tx_pwr_mw(),
    {3 => 102}, q(Values that are not a level are omitted));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->dot11_cur_tx_pwr_mw(),
    {}, q(No data returns empty hash));
}

1;
