# Test::SNMP::Info::LLDP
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

package Test::SNMP::Info::LLDP;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::LLDP;

sub setup : Tests(setup) {
  my $test = shift;
  $test->SUPER::setup;

  # Start with a common cache that will serve most tests
  my $cache_data = {
    '_lldp_sys_cap'           => pack("H*", '2800'),
    '_i_description'          => 1,
    '_i_alias'                => 1,
    '_lldp_rem_pid'           => 1,
    '_lldp_rman_addr'         => 1,
    '_lldp_rem_pid_type'      => 1,
    '_lldp_rem_desc'          => 1,
    '_lldp_rem_sysdesc'       => 1,
    '_lldp_rem_sysname'       => 1,
    '_lldp_rem_id_type'       => 1,
    '_lldp_rem_id'            => 1,
    '_lldp_loc_id_os'         => pack("H*", 'ABCD12345678'),
    '_lldp_loc_id_type'       => 'macAddress',
    '_lldp_rem_cap_spt'       => 1,
    '_lldp_rem_media_cap_spt' => 1,
    'store'                   => {
      'i_description' =>
        {'10' => 'GigabitEthernet0/0/6', '12' => 'GigabitEthernet0/0/8',},
      'i_alias'           => {'12'                => 'My uplink alias'},
      'lldp_rem_pid'      => {'0.6.1'             => 'Gi0/48'},
      'lldp_rman_addr'    => {'0.6.1.1.4.1.2.3.4' => 'unknown'},
      'lldp_rem_pid_type' => {'0.6.1'             => 'interfaceName'},
      'lldp_rem_desc'     => {'0.6.1'             => 'GigabitEthernet0/48'},
      'lldp_rem_sysdesc' =>
        {'0.6.1' => 'C2960 Software (C2960-LANBASEK9-M), Version 12.2(37)SE'},
      'lldp_rem_sysname'       => {'0.6.1' => 'My C2960'},
      'lldp_rem_id_type'       => {'0.6.1' => 'macAddress'},
      'lldp_rem_id'            => {'0.6.1' => pack("H*", 'ABCD12345678')},
      'lldp_rem_cap_spt'       => {'0.6.1' => pack("H*", '2800')},
      'lldp_rem_media_cap_spt' => {'0.6.1' => pack("H*", '4C')},
    }
  };
  $test->{info}->cache($cache_data);
}

# LLDP-V2-MIB rows in the shapes seen on a PAN-OS vsys capture ('0.17.1.1')
# and a live Comware 7 switch ('22612.2.1.1'), with no LLDP-MIB neighbors
sub _prime_v2 {
  my $test = shift;
  $test->{info}->clear_cache();
  $test->{info}->cache(
    { '_i_description'        => 1,
      '_lldp_v2_rem_id'       => 1,
      '_lldp_v2_rem_id_type'  => 1,
      '_lldp_v2_rem_pid'      => 1,
      '_lldp_v2_rem_pid_type' => 1,
      '_lldp_v2_rem_desc'     => 1,
      '_lldp_v2_rem_sysname'  => 1,
      '_lldp_v2_rem_sysdesc'  => 1,
      '_lldp_v2_rem_cap_spt'  => 1,
      'store'                 => {
        'i_description' => {'2' => 'GigabitEthernet1/0/1', '17' => 'ethernet1/12'},
        'lldp_v2_rem_id' => {
          '0.17.1.1'    => pack("H*", '20283e6ee311'),
          '22612.2.1.1' => pack("H*", '62bd1fc10a13'),
        },
        'lldp_v2_rem_id_type' =>
          {'0.17.1.1' => 'macAddress', '22612.2.1.1' => 'macAddress'},
        'lldp_v2_rem_pid' => {
          '0.17.1.1'    => '10GE2/4/0/7',
          '22612.2.1.1' => pack("H*", '62bd1fc10a13'),
        },
        'lldp_v2_rem_pid_type' =>
          {'0.17.1.1' => 'interfaceName', '22612.2.1.1' => 'macAddress'},
        'lldp_v2_rem_desc' =>
          {'0.17.1.1' => 'Core uplink', '22612.2.1.1' => 'eth1'},
        'lldp_v2_rem_sysname' =>
          {'0.17.1.1' => 'core-router-1', '22612.2.1.1' => 'lab-host'},
        'lldp_v2_rem_sysdesc' => {'22612.2.1.1' => 'Alpine Linux v3.20'},
        'lldp_v2_rem_cap_spt' => {'0.17.1.1' => pack("H*", '28c0')},
      }
    }
  );
  return;
}

# LLDP-V2-MIB management addresses for the Comware-shaped neighbor
sub _prime_v2_rman {
  my ($test, @keys) = @_;
  $test->_prime_v2;
  $test->{info}{'_lldp_v2_rman_addr'} = 1;
  $test->{info}{store}{lldp_v2_rman_addr} = {map { $_ => 'ifIndex' } @keys};
  return;
}

sub _lldp_rem : Tests(5) {
  my $test = shift;
  my $info = $test->{info};

  cmp_deeply($info->_lldp_rem('lldp_rem_id'),
    {'0.6.1' => pack("H*", 'ABCD12345678')},
    q(LLDP-MIB rows pass through));

  $test->_prime_v2;
  $info->{store}{lldp_v2_rem_id}{'22612.2.2.1'} = pack("H*", '62bd1fc10a13');
  $info->{store}{lldp_v2_rem_id}{'22612.2.3.1'} = pack("H*", '62bd1fc10a13');
  cmp_deeply(
    [sort keys %{$info->_lldp_rem('lldp_rem_id')}],
    ['0.17.1.1', '22612.2.1.1', '22612.2.2.1', '22612.2.3.1'],
    q(Without lldpV2DestAddressTable every agent is kept)
  );

  delete $info->{_lldp_v2_agent};
  $info->{'_lldp_v2_dest_mac'} = 1;
  $info->{store}{lldp_v2_dest_mac} = {
    1 => pack("H*", '0180c200000e'),
    2 => pack("H*", '0180c2000003'),
    3 => pack("H*", '0180c2000000'),
  };
  cmp_deeply(
    [sort keys %{$info->_lldp_rem('lldp_rem_id')}],
    ['0.17.1.1', '22612.2.1.1'],
    q(Only the nearest-bridge agent is kept)
  );

  $info->{store}{lldp_v2_rem_id}{'17'} = pack("H*", '20283e6ee311');
  warnings_are { $info->_lldp_rem('lldp_rem_id') } [],
    q(A key without a destination index field does not warn);

  # Comware serves both MIBs for the same neighbor; reading both would
  # report it twice under two keys
  $info->clear_cache();
  $info->cache(
    { '_lldp_rem_id'          => 1,
      '_lldp_rem_id_type'     => 1,
      '_lldp_v2_rem_id'       => 1,
      '_lldp_v2_rem_id_type'  => 1,
      'store'                 => {
        'lldp_rem_id'         => {'22612.2.1'   => pack("H*", '62bd1fc10a13')},
        'lldp_rem_id_type'    => {'22612.2.1'   => 'macAddress'},
        'lldp_v2_rem_id'      => {'22612.2.1.1' => pack("H*", '62bd1fc10a13')},
        'lldp_v2_rem_id_type' => {'22612.2.1.1' => 'macAddress'},
      }
    }
  );
  cmp_deeply($info->lldp_id(), {'22612.2.1' => '62:bd:1f:c1:0a:13'},
    q(Neighbors in both MIBs are reported once, from LLDP-MIB));
}

sub hasLLDP : Tests(6) {
  my $test = shift;

  can_ok($test->{info}, 'hasLLDP');
  is($test->{info}->hasLLDP(), 1, q(Has 'lldpLocSysCapEnabled' has LLDP));

  delete $test->{info}{_lldp_sys_cap};
  is($test->{info}->hasLLDP(),
    1, q(No 'lldpLocSysCapEnabled', but has neighbors, has LLDP));

  $test->{info}->clear_cache();
  is($test->{info}->hasLLDP(),
    undef, q(No 'lldpLocSysCapEnabled' and no neighbors, no LLDP undef));

  $test->{info}{'_lldp_v2_sys_cap'} = pack("H*", '2800');
  is($test->{info}->hasLLDP(), 1,
    q(Has 'lldpV2LocSysCapEnabled' has LLDP));

  $test->{info}->clear_cache();
  $test->{info}{'_lldp_v2_rem_id'} = 1;
  $test->{info}{store}{lldp_v2_rem_id}
    = {'0.17.1.1' => pack("H*", '20283e6ee311')};
  is($test->{info}->hasLLDP(), 1, q(Only LLDP-V2-MIB neighbors, has LLDP));
}

sub _lldp_source : Tests(5) {
  my $test = shift;
  my $info = $test->{info};

  is($info->_lldp_source(), 'v1', q(LLDP-MIB neighbors use LLDP-MIB));

  $info->clear_cache();
  $info->cache(
    { '_lldp_rem_id'    => 1,
      '_lldp_v2_rem_id' => 1,
      'store'           => {
        'lldp_rem_id'    => {'22612.2.1'   => pack("H*", '62bd1fc10a13')},
        'lldp_v2_rem_id' => {'22612.2.1.1' => pack("H*", '62bd1fc10a13')},
      }
    }
  );
  is($info->_lldp_source(), 'v1',
    q(Neighbors in both MIBs use LLDP-MIB only));

  $info->clear_cache();
  $info->cache(
    { '_lldp_sys_cap'   => pack("H*", '2800'),
      '_lldp_rem_id'    => 1,
      '_lldp_v2_rem_id' => 1,
      'store'           => {
        'lldp_rem_id'    => {},
        'lldp_v2_rem_id' => {'0.17.1.1' => pack("H*", '20283e6ee311')},
      }
    }
  );
  is($info->_lldp_source(), 'v2',
    q(LLDP-MIB capabilities do not block LLDP-V2-MIB neighbors));

  $info->clear_cache();
  is($info->_lldp_source(), undef, q(No neighbors in either MIB));

  # Not walked again: a device without neighbors would otherwise repeat two
  # empty walks on every topology call
  $info->{'_lldp_v2_rem_id'} = 1;
  $info->{store}{lldp_v2_rem_id} = {'0.17.1.1' => pack("H*", '20283e6ee311')};
  is($info->_lldp_source(), undef, q(No neighbors is memoized until clear_cache));
}

sub _lldp_v2_agent : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $test->_prime_v2;
  is($info->_lldp_v2_agent(), undef, q(No lldpV2DestAddressTable, no agent));

  $info->{'_lldp_v2_dest_mac'} = 1;
  $info->{store}{lldp_v2_dest_mac} = {1 => pack("H*", '0180c200000e')};
  is($info->_lldp_v2_agent(), undef, q(No agent is memoized until clear_cache));

  delete $info->{_lldp_v2_agent};
  is($info->_lldp_v2_agent(), 1, q(Nearest-bridge agent index));
}

sub lldp_if : Tests(10) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_if');

  # The LLDP class ISA 'SNMP::Info' but does not include %SNMP::Info::FUNCS
  # in %SNMP::Info::LLDP::FUNCS so we need to insert i_description and i_alias
  # so that we can test this method, otherwise even though values are in cache
  # the AUTOLOAD method for them won't be created
  $test->{info}{funcs}{i_description} = 'ifDescr';
  $test->{info}{funcs}{i_alias}       = 'ifAlias';

  # Method uses a partial fetch which ignores the cache and reloads data
  # therefore we must use the mocked session. Populate the session data
  # so that the mock_getnext() has data to fetch.
  my $data = {'LLDP-MIB::lldpLocPortDesc' => {6 => 'GigabitEthernet0/0/6'}};
  $test->{info}{sess}{Data} = $data;

  my $expected = {'0.6.1' => '10'};

  cmp_deeply($test->{info}->lldp_if(),
    $expected, q(Mapping of LLDP interface using 'ifDescr' has expected value));

  # Case where ifIndex isn't used as LldpPortNumber and
  # lldpLocPortDesc cross references to ifAlias. This is from a
  # Huawei VRP S5720
  # Use a different cache index to ensure different test results
  $test->{info}{store}{lldp_rem_pid} = {'5656.8.1' => 'interfaceName'};
  $data = {'LLDP-MIB::lldpLocPortDesc' => {8 => 'My uplink alias'}};
  $test->{info}{sess}{Data} = $data;

  $expected = {'5656.8.1' => '12'};

  cmp_deeply($test->{info}->lldp_if(),
    $expected, q(Mapping of LLDP interface using 'ifAlias' has expected value));

  # Default / last resort no matching ifDescr or ifAlias so assume
  # LldpPortNumber is the same as ifIndex
  # Use a different cache index to ensure different test results
  $test->{info}{store}{lldp_rem_pid} = {'0.11.1' => 'interfaceName'};
  $test->{info}{sess}{Data} = {};

  $expected = {'0.11.1' => '11'};

  cmp_deeply($test->{info}->lldp_if(),
    $expected, q(Mapping of LLDP interface using 'ifIndex' has expected value));

  # Dell OS10 numbers LLDP ports 4, 612, 616 (not ifIndex, not bridge port)
  # and serves only lldpLocPortId, holding the interface name
  $test->{info}{funcs}{ifName} = 'ifName';
  $test->{info}{store}{lldp_rem_pid} = {'5700.612.2' => 'ethernet1/1/25'};
  $test->{info}{store}{i_description}
    = {'10' => 'mgmt1/1/1', '15' => 'ethernet1/1/3', '37' => 'ethernet1/1/25'};
  $test->{info}{sess}{Data} = {
    'LLDP-MIB::lldpLocPortId' => {612 => 'ethernet1/1/25', 4 => 'mgmt1/1/1'},
    'IF-MIB::ifName'          =>
      {10 => 'mgmt1/1/1', 15 => 'ethernet1/1/3', 37 => 'ethernet1/1/25'},
  };
  cmp_deeply($test->{info}->lldp_if(), {'5700.612.2' => '37'},
    q(lldpLocPortId matched to ifName when lldpLocPortDesc is absent));

  # Port 4 is also bridge port 4 (ifIndex 15) on OS10; the name decides
  $test->{info}{store}{lldp_rem_pid} = {'4500.4.1' => 'Gi1/0/6'};
  cmp_deeply($test->{info}->lldp_if(), {'4500.4.1' => '10'},
    q(lldpLocPortId match ignores the local port number));

  # lldpLocPortId that names ifDescr but no ifName
  delete $test->{info}{$_} for qw/_ifName _lldp_lport_id/;
  delete $test->{info}{store}{$_} for qw/ifName lldp_lport_id/;
  $test->{info}{store}{lldp_rem_pid} = {'0.9.1' => 'Gi0/1'};
  $test->{info}{store}{i_description} = {'21' => 'Port 9'};
  $test->{info}{sess}{Data} = {
    'LLDP-MIB::lldpLocPortId' => {9 => 'Port 9'},
    'IF-MIB::ifName'          => {21 => 'gi9'},
  };
  cmp_deeply($test->{info}->lldp_if(), {'0.9.1' => '21'},
    q(lldpLocPortId matched to ifDescr when no ifName matches));

  # lldpLocPortDesc still wins when it matches a different port
  $test->{info}{store}{i_description} = {'21' => 'Port 9', '22' => 'Uplink'};
  $test->{info}{sess}{Data} = {
    'LLDP-MIB::lldpLocPortDesc' => {9 => 'Uplink'},
    'LLDP-MIB::lldpLocPortId'   => {9 => 'Port 9'},
  };
  cmp_deeply($test->{info}->lldp_if(), {'0.9.1' => '22'},
    q(lldpLocPortDesc match is preferred over lldpLocPortId));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_if(), {}, q(No data returns empty hash));

  $test->_prime_v2;
  cmp_deeply($test->{info}->lldp_if(), {'0.17.1.1' => 17, '22612.2.1.1' => 2},
    q(LLDP-V2-MIB takes the ifIndex from the index));
}

# Shapes from a vJunos-switch MLAG peer: both ICL members carry the same
# ifAlias, which Junos serves as lldpLocPortDesc, and lldpRemLocalPortNum
# is the ifIndex
sub _prime_shared_alias {
  my $test = shift;

  $test->{info}{funcs}{i_description} = 'ifDescr';
  $test->{info}{funcs}{i_alias}       = 'ifAlias';
  $test->{info}{funcs}{ifName}        = 'ifName';
  $test->{info}{store}{i_description}
    = {'531' => 'ge-0/0/0', '532' => 'ge-0/0/1', '533' => 'ge-0/0/2'};
  $test->{info}{store}{i_alias}
    = {'531' => 'icl-vjunos2', '532' => 'icl-vjunos2', '533' => 'edge1'};
  $test->{info}{store}{lldp_rem_pid}
    = {'46.531.2' => '531', '46.532.3' => '532', '41.533.1' => 'Ethernet1'};
  $test->{info}{sess}{Data} = {
    'LLDP-MIB::lldpLocPortDesc' =>
      {531 => 'icl-vjunos2', 532 => 'icl-vjunos2', 533 => 'edge1'},
    'LLDP-MIB::lldpLocPortId' => {531 => '531', 532 => '532', 533 => '533'},
    'IF-MIB::ifName' =>
      {531 => 'ge-0/0/0', 532 => 'ge-0/0/1', 533 => 'ge-0/0/2'},
  };
  return;
}

sub lldp_if__description_shared_by_two_ports__keeps_each_local_port : Tests(1) {
  my $test = shift;

  $test->_prime_shared_alias;

  cmp_deeply(
    $test->{info}->lldp_if(),
    {'46.531.2' => '531', '46.532.3' => '532', '41.533.1' => '533'},
    q(Each port sharing an ifAlias keeps its own ifIndex)
  );
}

sub lldp_if__shared_description__falls_back_to_port_id : Tests(1) {
  my $test = shift;

  $test->_prime_shared_alias;
  $test->{info}{store}{lldp_rem_pid} = {'46.7.2' => '531'};
  $test->{info}{sess}{Data}{'LLDP-MIB::lldpLocPortDesc'}
    = {7 => 'icl-vjunos2'};
  $test->{info}{sess}{Data}{'LLDP-MIB::lldpLocPortId'} = {7 => 'ge-0/0/2'};

  cmp_deeply(
    $test->{info}->lldp_if(),
    {'46.7.2' => '533'},
    q(A shared ifAlias falls through to lldpLocPortId)
  );
}

sub lldp_ip : Tests(7) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_ip');

  my $expected = {'0.6.1' => '1.2.3.4'};

  cmp_deeply($test->{info}->lldp_ip(),
    $expected, q(Remote LLDP IPv4 has expected value));

  # Exchange the IPv4 address with the same IPv6 address
  $test->{info}{store}{lldp_rman_addr}
    = {'0.6.1.2.16.0.0.0.0.0.0.0.0.0.0.255.255.1.2.3.4' => 'unknown'};

  cmp_deeply($test->{info}->lldp_ip(), {'0.6.1' => '0.0.0.0'},
    q(MAC chassis ID with no IPv4 address returns 0.0.0.0));

  # Shaped from a Huawei CE6810: MAC chassis IDs, some with no address
  $test->{info}{store}{lldp_rman_addr}
    = {'356859085.12.1.1.4.192.0.2.21' => 'ifIndex'};
  $test->{info}{store}{lldp_rem_id_type} = {
    '356859085.12.1' => 'macAddress',
    '356859085.13.1' => 'macAddress',
    '356859085.40.1' => 'local',
  };
  cmp_deeply($test->{info}->lldp_ip(),
    {'356859085.12.1' => '192.0.2.21', '356859085.13.1' => '0.0.0.0'},
    q(Address kept, MAC chassis without one is 0.0.0.0, others omitted));

  $test->{info}{store}{lldp_rem_id_type} = {'356859085.12.1' => 'local'};
  cmp_deeply($test->{info}->lldp_ip(), {'356859085.12.1' => '192.0.2.21'},
    q(Chassis ID other than a MAC adds nothing));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_ip(), {}, q(No data returns empty hash));

  $test->_prime_v2_rman('22612.2.1.1.1.4.192.0.2.10', '22612.2.1.1.2.16.32.1.13.184.0.0.0.0.0.0.0.0.0.0.0.10', '22612.2.1.1.6.6.98.189.31.193.10.19');
  cmp_deeply($test->{info}->lldp_ip(),
    {'22612.2.1.1' => '192.0.2.10', '0.17.1.1' => '0.0.0.0'},
    q(LLDP-V2-MIB IPv4 and MAC chassis keyed like lldp_if));
}

sub lldp_ipv6 : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_ipv6');

  my $expected = {'0.6.1' => '0000:0000:0000:0000:0000:ffff:0102:0304'};

  cmp_deeply($test->{info}->lldp_ipv6(),
    {}, q(Address format other than IPv6 returns empty hash));

  # Exchange the IPv4 address with the same IPv6 address
  $test->{info}{store}{lldp_rman_addr}
    = {'0.6.1.2.16.0.0.0.0.0.0.0.0.0.0.255.255.1.2.3.4' => 'ifIndex'};

  cmp_deeply($test->{info}->lldp_ipv6(),
    $expected, q(Remote LLDP IPv6 has expected value));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_ip(), {}, q(No data returns empty hash));

  $test->_prime_v2_rman('22612.2.1.1.1.4.192.0.2.10', '22612.2.1.1.2.16.32.1.13.184.0.0.0.0.0.0.0.0.0.0.0.10', '22612.2.1.1.6.6.98.189.31.193.10.19');
  cmp_deeply(
    $test->{info}->lldp_ipv6(),
    {'22612.2.1.1' => '2001:0db8:0000:0000:0000:0000:0000:000a'},
    q(LLDP-V2-MIB IPv6)
  );
}

# Hash order varies between runs, so several neighbors with the same two
# addresses show a choice that depends on it.
sub _prime_neighbors_with {
    my ( $test, @addresses ) = @_;

    my %rows;
    foreach my $port ( 1 .. 12 ) {
        $rows{"0.$port.1.$_"} = 'ifIndex' foreach @addresses;
    }
    $test->{info}{'_lldp_rman_addr'}       = 1;
    $test->{info}{store}{lldp_rman_addr}   = \%rows;
    $test->{info}{'_lldp_rem_id_type'}     = 1;
    $test->{info}{store}{lldp_rem_id_type} = {};
    return;
}

sub several_addresses : Tests(7) {
    my $test = shift;
    my $info = $test->{info};
    my $each = sub {
        my $addr = shift;
        return { map { ( "0.$_.1" => $addr ) } 1 .. 12 };
    };

    # As an HP ProCurve serves it
    $test->_prime_neighbors_with( '1.4.0.0.0.0', '1.4.10.1.1.1' );
    is_deeply( $info->lldp_ip(), $each->('10.1.1.1'), '0.0.0.0 is skipped' );

    $test->_prime_neighbors_with( '1.4.192.0.2.9', '1.4.127.0.0.1',
        '1.4.169.254.1.1' );
    is_deeply( $info->lldp_ip(), $each->('192.0.2.9'),
        'Loopback and link-local are skipped' );

    $test->_prime_neighbors_with( '1.4.192.0.2.7', '1.4.192.0.2.5',
        '1.4.192.0.2.6' );
    is_deeply( $info->lldp_ip(), $each->('192.0.2.5'),
        'Same address every time' );

    $test->_prime_neighbors_with('1.4.0.0.0.0');
    is_deeply( $info->lldp_ip(), $each->('0.0.0.0'),
        'An only address of 0.0.0.0 is kept' );

    my $global     = '2.16.32.1.13.184.0.0.0.0.0.0.0.0.0.0.0.10';
    my $link_local = '2.16.254.128.0.0.0.0.0.0.0.0.0.0.0.0.0.1';
    $test->_prime_neighbors_with( $global, $link_local );
    is_deeply(
        $info->lldp_ipv6(),
        $each->('2001:0db8:0000:0000:0000:0000:0000:000a'),
        'IPv6 link-local is skipped'
    );
    $test->_prime_neighbors_with($link_local);
    is_deeply(
        $info->lldp_ipv6(),
        $each->('fe80:0000:0000:0000:0000:0000:0000:0001'),
        'An only link-local address is kept'
    );

    $test->_prime_neighbors_with( '6.6.2.0.0.0.0.2', '6.6.2.0.0.0.0.1' );
    is_deeply(
        $info->lldp_mac(),
        $each->('02:00:00:00:00:01'),
        'Same MAC every time'
    );
}

sub lldp_mac : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_mac');

  my $expected = {'0.6.1' => '01:23:45:67:89:ab'};

  cmp_deeply($test->{info}->lldp_mac(),
    {}, q(Address format other than MAC returns empty hash));

  # Exchange the IPv4 address with MAC
  $test->{info}{store}{lldp_rman_addr}
    = {'0.6.1.6.6.01.35.69.103.137.171' => 'ifIndex'};

  cmp_deeply($test->{info}->lldp_mac(),
    $expected, q(Remote LLDP MAC has expected value));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_mac(), {}, q(No data returns empty hash));

  $test->_prime_v2_rman('22612.2.1.1.1.4.192.0.2.10', '22612.2.1.1.2.16.32.1.13.184.0.0.0.0.0.0.0.0.0.0.0.10', '22612.2.1.1.6.6.98.189.31.193.10.19');
  cmp_deeply($test->{info}->lldp_mac(),
    {'22612.2.1.1' => '62:bd:1f:c1:0a:13'}, q(LLDP-V2-MIB MAC));
}

# This has been really been tested in the lldp_ip, lldp_ipv6, and lldp_mac but
# tested here for completeness
sub lldp_addr : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_addr');

  $test->{info}{store}{lldp_rman_addr} = {
    '0.6.1.1.4.1.2.3.4'                              => 'unknown',
    '0.8.1.2.16.0.0.0.0.0.0.0.0.0.0.255.255.1.2.3.4' => 'ifIndex',
    '0.10.1.6.6.01.35.69.103.137.171'                => 'ifIndex'
  };

  my $expected = {
    '0.6.1'  => '1.2.3.4',
    '0.8.1'  => '0000:0000:0000:0000:0000:ffff:0102:0304',
    '0.10.1' => '01:23:45:67:89:ab',
  };

  cmp_deeply($test->{info}->lldp_addr(),
    $expected, q(Remote LLDP addresses have expected values));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_addr(), {}, q(No data returns empty hash));

  # lldp_addr keys by the common index, so one neighbor with three addresses
  # collapses to one key; use one address
  $test->_prime_v2_rman('22612.2.1.1.1.4.192.0.2.10');
  cmp_deeply($test->{info}->lldp_addr(), {'22612.2.1.1' => '192.0.2.10'},
    q(LLDP-V2-MIB addresses keep the four-part index));
}

# Dual-stack neighbors advertise an IPv4 and an IPv6 address each
sub lldp_addrs : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_addrs');

  $test->{info}{store}{lldp_rman_addr} = {
    '0.2.3.2.16.32.1.13.184.0.16.0.0.0.0.0.0.0.0.0.2' => 'ifIndex',
    '0.2.3.1.4.172.20.20.15'                         => 'ifIndex',
    '0.4.5.1.4.10.0.2.1'                             => 'ifIndex',
    '0.4.5.2.16.32.1.13.184.0.2.0.0.0.0.0.0.0.0.0.1' => 'ifIndex',
    '0.10.1.6.6.01.35.69.103.137.171'                => 'ifIndex',
  };

  cmp_deeply(
    $test->{info}->lldp_addrs(),
    { '0.2.3' => ['172.20.20.15', '2001:0db8:0010:0000:0000:0000:0000:0002'],
      '0.4.5' => ['10.0.2.1',     '2001:0db8:0002:0000:0000:0000:0000:0001'],
      '0.10.1' => ['01:23:45:67:89:ab'],
    },
    q(Every address of each neighbor, IPv4 before IPv6)
  );

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_addrs(), {}, q(No data returns empty hash));

  $test->_prime_v2_rman('22612.2.1.1.1.4.192.0.2.10',
    '22612.2.1.1.2.16.32.1.13.184.0.0.0.0.0.0.0.0.0.0.0.10');
  cmp_deeply(
    $test->{info}->lldp_addrs(),
    { '22612.2.1.1' =>
        ['192.0.2.10', '2001:0db8:0000:0000:0000:0000:0000:000a']
    },
    q(LLDP-V2-MIB addresses keep the four-part index)
  );
}

# Rows as served by a Fabric Interconnect: a one-number index with no
# address type or address after the neighbor key
sub lldp_addr__index_without_address__skipped_without_warning : Tests(3) {
  my $test = shift;

  my @warnings;
  local $SIG{__WARN__} = sub { push @warnings, @_ };
  $test->{info}{store}{lldp_rman_addr} = {
    '83886080' => 0, '83890176' => 'ifIndex', '83894272' => 'ifIndex',
  };
  cmp_deeply($test->{info}->lldp_addr(), {}, q(Malformed rows are skipped));

  $test->{info}{store}{lldp_rman_addr}{'0.6.1.1.4.1.2.3.4'} = 'unknown';
  $test->{info}{store}{lldp_rman_addr}{'0.6.1'} = 'unknown';
  cmp_deeply($test->{info}->lldp_ip(), {'0.6.1' => '1.2.3.4'},
    q(Valid rows beside malformed ones are kept));
  cmp_deeply(\@warnings, [], q(No warnings));
}

sub lldp_port__padded_text : Tests(5) {
  my $test  = shift;
  my $info  = $test->{info};
  my $store = $info->{store};

  $store->{lldp_rem_desc}     = {'0.6.1' => "Uplink\0\0"};
  $store->{lldp_rem_pid}      = {'0.6.1' => "Gi0/48\0"};
  $store->{lldp_rem_pid_type} = {'0.6.1' => 'interfaceAlias'};
  cmp_deeply($info->lldp_rem_desc(),
    {'0.6.1' => 'Uplink'}, 'lldp_rem_desc__padded__has_no_nulls');
  cmp_deeply($info->lldp_port(),
    {'0.6.1' => 'Uplink'}, 'lldp_port__padded_description__has_no_nulls');

  $store->{lldp_rem_pid_type} = {'0.6.1' => 'interfaceName'};
  cmp_deeply($info->lldp_port(),
    {'0.6.1' => 'Gi0/48'}, 'lldp_port__padded_interface_name__has_no_nulls');

  $store->{lldp_rem_desc}     = {'0.6.1' => ''};
  $store->{lldp_rem_pid_type} = {'0.6.1' => 'interfaceAlias'};
  cmp_deeply($info->lldp_port(),
    {'0.6.1' => 'Gi0/48'}, 'lldp_port__padded_port_id__has_no_nulls');

  $info->{_lldp_v2_rem_desc} = 1;
  $store->{lldp_v2_rem_desc} = {'0.6.1.1' => "Uplink\0"};
  cmp_deeply($info->lldp_v2_rem_desc(),
    {'0.6.1.1' => 'Uplink'}, 'lldp_v2_rem_desc__padded__has_no_nulls');
}

sub lldp_port : Tests(11) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_port');

  my $expected = {'0.6.1' => 'Gi0/48'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected, q(Remote port type 'interfaceName' uses 'lldpRemPortId'));

  # Default to lldpRemPortDesc by making type interfaceAlias
  $test->{info}{store}{lldp_rem_pid_type} = {'0.6.1' => 'interfaceAlias'};

  $expected = {'0.6.1' => 'GigabitEthernet0/48'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected, q(Remote port type 'interfaceAlias' uses 'lldpRemPortDesc'));

  # Netgear XSM7224S - local type w/ ifName
  $test->{info}{store} = {
    lldp_rem_pid_type => {'0.11.1' => 'local'},
    lldp_rem_desc     => {'0.11.1' => ''},
    lldp_rem_pid      => {'0.11.1' => '1/0/1'},
  };

  $expected = {'0.11.1' => '1/0/1'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected, q(Remote port type 'local' and 'lldpRemPortId' not digits));

  # Alcatel/Nokia - local type w/ ifIndex
  $test->{info}{store} = {
    lldp_rem_pid_type => {'0.15.1' => 'local'},
    lldp_rem_desc     => {'0.15.1' => 'My port descr'},
    lldp_rem_pid      => {'0.15.1' => '123'},
  };

  $expected = {'0.15.1' => 'My port descr'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected,
    q(Remote port type 'local' and 'ifIndex' uses 'lldpRemPortDesc'));

  # MAC /w descr
  $test->{info}{store} = {
    lldp_rem_pid_type => {'0.16.1' => 'macAddress'},
    lldp_rem_desc     => {'0.16.1' => 'My mac port descr'},
    lldp_rem_pid      => {'0.16.1' => pack("H*", '12345678AB')},
  };

  $expected = {'0.16.1' => 'My mac port descr'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected, q(Remote port type 'macAddress' uses 'lldpRemPortDesc'));

  # MAC w/o descr
  $test->{info}{store} = {
    lldp_rem_pid_type => {'0.16.1' => 'macAddress'},
    lldp_rem_desc     => {'0.16.1' => ''},
    lldp_rem_pid      => {'0.16.1' => pack("H*", '2345678ABCDE')},
  };

  $expected = {'0.16.1' => '23:45:67:8a:bc:de'};

  cmp_deeply($test->{info}->lldp_port(), $expected,
    q(Remote port type 'macAddress' no 'lldpRemPortDesc' uses 'lldpRemPortId'));

  # Ethernet Routing Switch single
  $test->{info}{store} = {
    lldp_rem_sysdesc  => {'0.25.1' => 'Ethernet Routing Switch 4550T-PWR'},
    lldp_rem_pid_type => {'0.25.1' => 'macAddress'},
    lldp_rem_desc     => {'0.25.1' => 'Port 50'},
    lldp_rem_pid      => {'0.25.1' => pack("H*", '2345678ABC')},
  };

  $expected = {'0.25.1' => '1.50'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected, q(Remote Ethernet Routing Switch 'lldpRemPortDesc' munged));

  # Ethernet Routing Switch single
  $test->{info}{store} = {
    lldp_rem_sysdesc  => {'1.25.1' => 'Ethernet Routing Switch 4550T-PWR'},
    lldp_rem_pid_type => {'1.25.1' => 'macAddress'},
    lldp_rem_desc     => {'1.25.1' => 'Unit 2 Port 50'},
    lldp_rem_pid      => {'1.25.1' => pack("H*", '2345678ABC')},
  };

  $expected = {'1.25.1' => '2.50'};

  cmp_deeply($test->{info}->lldp_port(),
    $expected,
    q(Remote Ethernet Routing Switch stack 'lldpRemPortDesc' munged));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_port(), {}, q(No data returns empty hash));

  $test->_prime_v2;
  cmp_deeply(
    $test->{info}->lldp_port(),
    {'0.17.1.1' => '10GE2/4/0/7', '22612.2.1.1' => 'eth1'},
    q(LLDP-V2-MIB interfaceName port ID, and description over a MAC port ID)
  );
}

sub lldp_id : Tests(6) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_id');

  my $expected = {'0.6.1' => 'ab:cd:12:34:56:78'};

  cmp_deeply($test->{info}->lldp_id(),
    $expected, q(Remote LLDP ID type 'macAddress' has expected value));

  $test->{info}{store} = {
    lldp_rem_id_type => {'1.25.1' => 'networkAddress'},
    lldp_rem_id      => {'1.25.1' => pack("H*", '010A141E28')},
  };

  $expected = {'1.25.1' => '10.20.30.40'};

  cmp_deeply($test->{info}->lldp_id(),
    $expected, q(Remote LLDP ID type 'networkAddress' has expected value));

  # SONiC and FortiSwitch serve a MAC chassis ID as text
  $test->{info}{store} = {
    lldp_rem_id_type => {'1815564525.47.10' => 'macAddress'},
    lldp_rem_id      => {'1815564525.47.10' => '02:00:5E:00:53:02'},
  };

  cmp_deeply(
    $test->{info}->lldp_id(),
    {'1815564525.47.10' => '02:00:5e:00:53:02'},
    q(Remote LLDP ID type 'macAddress' served as text is read)
  );

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_id(), {}, q(No data returns empty hash));

  $test->_prime_v2;
  cmp_deeply(
    $test->{info}->lldp_id(),
    {'0.17.1.1' => '20:28:3e:6e:e3:11', '22612.2.1.1' => '62:bd:1f:c1:0a:13'},
    q(LLDP-V2-MIB chassis IDs)
  );
}

sub lldp_id__text_and_addresses : Tests(6) {
  my $test = shift;
  my $info = $test->{info};

  my %cases = (
    'padded_name'  => ['local', "switch-1\0\0", 'switch-1'],
    'plain_name'   => ['chassisComponent', 'switch', 'switch'],
    'ipv6_address' => ['networkAddress',
      pack('C n8', 2, 0x2001, 0xdb8, 0, 0, 0, 0, 0, 1), '2001:db8:0:0:0:0:0:1'],
    'ipv4_text'    => ['networkAddress', '192.0.2.1', '192.0.2.1'],
    'other_family' => ['networkAddress', "\x07" . '12345678', '12345678'],
  );
  foreach my $case (sort keys %cases) {
    my ($type, $id, $expected) = @{$cases{$case}};
    $info->{store} = {
      lldp_rem_id_type => {'1.25.1' => $type}, lldp_rem_id => {'1.25.1' => $id},
    };
    is($info->lldp_id()->{'1.25.1'}, $expected, "lldp_id__${case}__is_text");
  }

  $info->{_lldp_loc_id_type} = 'local';
  $info->{_lldp_loc_id_os}   = "switch-1\0";
  is($info->lldp_loc_id(), 'switch-1', 'lldp_loc_id__padded_name__is_text');
}

sub lldp_loc_id : Tests(4) {
  my $test = shift;
  can_ok($test->{info}, 'lldp_loc_id');


  my $expected = 'ab:cd:12:34:56:78';

  cmp_deeply($test->{info}->lldp_loc_id(),
    $expected, q(Local LLDP ID type 'macAddress' has expected value));

  $test->{info}{_lldp_loc_id_os} = '02:00:5E:00:53:01';
  cmp_deeply(
    $test->{info}->lldp_loc_id(),
    '02:00:5e:00:53:01',
    q(Local LLDP ID type 'macAddress' served as text is read)
  );

  $test->{info}{_lldp_loc_id_os} = 'switch-1';
  cmp_deeply(
    $test->{info}->lldp_loc_id(),
    undef,
    q(Local LLDP ID type 'macAddress' that is not a MAC returns undef)
  );
}



sub lldp_platform : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_platform');

  my $expected
    = {'0.6.1' => 'C2960 Software (C2960-LANBASEK9-M), Version 12.2(37)SE'};

  cmp_deeply($test->{info}->lldp_platform(),
    $expected, q(Remote platform using 'lldpRemSysDesc'));

  delete $test->{info}{_lldp_rem_sysdesc};

  $expected = {'0.6.1' => 'My C2960'};

  cmp_deeply($test->{info}->lldp_platform(),
    $expected, q(Remote platform using 'lldpRemSysName'));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_platform(), {}, q(No data returns empty hash));

  $test->_prime_v2;
  cmp_deeply(
    $test->{info}->lldp_platform(),
    {'0.17.1.1' => 'core-router-1', '22612.2.1.1' => 'Alpine Linux v3.20'},
    q(LLDP-V2-MIB platform from description, else name)
  );
}

sub lldp_cap : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_cap');

  my $expected = ['bridge', 'router'];

  my $caps = $test->{info}->lldp_cap();

  cmp_set($caps->{'0.6.1'}, $expected,
    q(Caps emumerated correctly));

  $test->{info}{store}{lldp_rem_cap_spt} = {'0.6.1' => pack("H*", '0000')};

  cmp_deeply($test->{info}->lldp_cap(), {}, q(Cap of zeros return empty hash));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_cap(), {}, q(No data returns empty hash));

  $test->_prime_v2;
  cmp_deeply(
    $test->{info}->lldp_cap(),
    {'0.17.1.1' => [qw/bridge router cVLANComponent sVLANComponent/]},
    q(LLDP-V2-MIB capability bits 8 and 9 are named)
  );
}

sub lldp_media_cap : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'lldp_media_cap');

  my $expected = {'0.6.1' => ['networkPolicy', 'extendedPD', 'inventory']};

  cmp_deeply($test->{info}->lldp_media_cap(),
    $expected, q(Caps emumerated correctly));

  $test->{info}{store}{lldp_rem_media_cap_spt}
    = {'0.6.1' => pack("H*", '0000')};

  cmp_deeply($test->{info}->lldp_media_cap(),
    {}, q(Cap of zeros return empty hash));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->lldp_media_cap(), {},
    q(No data returns empty hash));
}

1;
