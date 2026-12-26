# Test::SNMP::Info::AMAP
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

package Test::SNMP::Info::AMAP;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::AMAP;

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

sub neighbors : Tests(6) {
  my $test = shift;
  my $info = $test->{info};

  my $mac  = '0.1.2.3.4';
  my $rows = {
    aipAMAPIpAddr => {
      "$mac.5.192.0.2.1" => 1, "$mac.5.192.0.2.2" => 1,
      "$mac.5.0.0.0.0"   => 1, "$mac.9.192.0.2.9" => 1,
    },
    aipAMAPLocalPort => {"1.$mac.5.7" => 24, "2.$mac.5.7" => 25},
    aipAMAPLocalSlot => {"1.$mac.5.7" => 1,  "2.$mac.5.7" => 1},
  };
  $info->{"_$_"} = 1 foreach keys %{$rows};
  $info->{store} = $rows;

  cmp_deeply($info->amap_ip(), {
    "1.$mac.5.7.192.0.2.1" => '192.0.2.1',
    "1.$mac.5.7.192.0.2.2" => '192.0.2.2',
    "2.$mac.5.7.192.0.2.1" => '192.0.2.1',
    "2.$mac.5.7.192.0.2.2" => '192.0.2.2',
  }, 'amap_ip__two_links_two_addresses__lists_each_pair');
  is($info->amap_port()->{"2.$mac.5.7.192.0.2.1"},
    '1/25', 'amap_port__two_links__names_the_local_port');
  is($info->error(), undef, '... and no error is reported');

  no warnings 'once';
  local $SNMP::Info::AMAP::MAX_NEIGHBOR_ROWS = 3;
  is(scalar keys %{$info->amap_ip()}, 3, 'amap_ip__over_the_limit__stops');
  like($info->error() // '', qr/more than 3 neighbor rows/,
    '... and reports why');
  delete $rows->{aipAMAPLocalPort};
  cmp_deeply($info->amap_ip(), {}, 'amap_ip__no_connections__is_empty');
}

1;
