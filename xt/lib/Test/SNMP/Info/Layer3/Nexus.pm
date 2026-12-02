# Test::SNMP::Info::Layer3::Nexus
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

package Test::SNMP::Info::Layer3::Nexus;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::Nexus;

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
  my $d_string = 'Cisco NX-OS(tm) n7000, Software (n7000-s1-dk9), ';
  $d_string .= 'Version 6.1(4), RELEASE SOFTWARE ';
  my $cache_data = {
    '_layers' => 70,
    '_description' => $d_string,

    # CISCO-ENTITY-VENDORTYPE-OID-MIB::cevChassisN7Kc7009
    '_id'   => '.1.3.6.1.4.1.9.12.3.1.3.932',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

# A captured NX-OSv, swA (Rapid-PVST+ and MST): no VLAN 1
# port is up, so the default context serves no STP scalar under
# Rapid-PVST+. cContextMappingTable names vlan-N contexts, and mst-N ones
# under MST only.
sub _context_index {
  my $name = shift;
  return join('.', length $name, map { ord } split //, $name);
}

sub _nxos_cache {
  my %arg      = @_;
  my @contexts = (qw/vlan-1 vlan-10 vlan-20/, @{$arg{mst_contexts} || []});
  my %store    = (
    stpx_rstp_port_role => {map { $_ => 'designated' } @{$arg{roles}}},
    vrf_name            => {map { _context_index($_) => '' } @contexts},
    %{$arg{store} || {}},
  );
  return {
    '_layers'        => 70,
    '_description'   => 'Cisco NX-OS(tm) Nexus9000 C9300v, Software (NXOS'
      . ' 64-bit), Version 10.6(2), RELEASE SOFTWARE',
    '_id'            => '.1.3.6.1.4.1.9.12.3.1.3.1951',
    '_stpx_stp_type' => $arg{type},
    %{$arg{scalars} || {}},
    (map { ("_$_" => 1) } keys %store),
    'store' => \%store,
  };
}

sub _nxos_mst_cache {
  my @mst = @_;
  return _nxos_cache(
    type         => 'mst',
    roles        => [qw/0.1 0.2 1.1 1.2 2.1 2.2/],
    mst_contexts => \@mst,
    scalars      => {'_stp_root' => pack('H*', '800002000000000a')},
    store        => {
      stpx_smst_vlans_mapped_1k2k => {
        0 => pack('H*', '7fdff7' . ('ff' x 253)),
        1 => pack('H*', '0020'),
        2 => pack('H*', '000008'),
      },
      stpx_smst_vlans_mapped_3k4k =>
        {0 => pack('H*', ('ff' x 255) . 'fe'), 1 => '', 2 => ''},
    },
  );
}

sub snmp_context : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nxos_mst_cache(qw/mst-0 mst-1 mst-2/));
  cmp_deeply($info->snmp_context('vlan', 10),
    {kind => 'vlan', id => 10, v2c => '%s@10', v3 => 'vlan-10'},
    'VLAN context: community suffix or SNMPv3');
  cmp_deeply($info->snmp_context('mst', 1),
    {kind => 'mst', id => 1, v2c => '%s@mst-1', v3 => 'mst-1'},
    'MST context where the agent lists it');

  $info->clear_cache();
  $info->cache(_nxos_mst_cache());
  is($info->snmp_context('mst', 1), undef, 'No MST context unlisted');
}

sub context_kinds__vrf__is_vrf : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  cmp_deeply($info->context_kinds('vrf'), ['vrf'], 'One context per VRF');
  cmp_deeply($info->context_kinds('stp'), ['vlan', 'mst'],
    'STP answer is unchanged');
}

sub _vrf_context_cache {
  my %mapped = @_;
  my $cache = _nxos_cache(store => {vrf_name => {
    _context_index('vlan-1') => '',
    _context_index('1')      => '',
    map { _context_index($_) => $mapped{$_} } keys %mapped,
  }});
  return $cache;
}

sub snmp_context__vrf_mapped__v3_is_context : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache(red => 'red'));
  cmp_deeply($info->snmp_context('vrf', 'red'),
    {kind => 'vrf', id => 'red', v2c => '%s@red', v3 => 'red'},
    'The context mapped to the VRF, by suffix or SNMPv3');
}

sub snmp_context__vrf_v2c__is_sprintf_template : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache(red => 'red'));
  is(sprintf($info->snmp_context('vrf', 'red')->{v2c}, 'public'),
    'public@red', 'The template takes the community');

  $info->clear_cache();
  $info->cache(_vrf_context_cache('r%d' => 'red'));
  is(sprintf($info->snmp_context('vrf', 'red')->{v2c}, 'public'),
    'public@r%d', 'A % in the context name is escaped');
}

sub snmp_context__vrf_other_context_name__v3_is_that_name : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache('ctx-r' => 'red'));
  cmp_deeply($info->snmp_context('vrf', 'red'),
    {kind => 'vrf', id => 'red', v2c => '%s@ctx-r', v3 => 'ctx-r'},
    'A context named otherwise is the VRF context');

  $info->clear_cache();
  $info->cache(_vrf_context_cache('zeta' => 'red', 'alpha' => 'red'));
  is($info->snmp_context('vrf', 'red')->{v3}, 'alpha',
    'With several contexts, the lowest sorted name');
}

sub snmp_context__vrf_unmapped__v3_is_name : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache());
  is($info->snmp_context('vrf', 'red')->{v3}, 'red',
    'No mapped context: the VRF name');

  $info->clear_cache();
  $info->cache(_vrf_context_cache(red => 'red', 'ctx-b' => 'blue'));
  is($info->snmp_context('vrf', 'blue')->{v3}, 'ctx-b',
    'Another VRF context does not hide this one');
}

sub snmp_context__vrf_name_is_context_of_other_vrf__nothing : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache(red => 'blue'));
  is($info->snmp_context('vrf', 'red'), undef,
    'red is unmapped and its name is blue\'s context: no answer');
  is($info->snmp_context('vrf', 'blue')->{v3}, 'red',
    'blue is served by the context named red');

  _nx_enter_context($info, 'red');
  is($info->vrf_neighbors('red'), undef,
    'A caller-named red cannot read blue\'s context as its own');
}

sub snmp_context__vrf_malformed_context_index__ignored : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nxos_cache(store => {vrf_name => {'2.99.100.101' => 'red'}}));
  is($info->snmp_context('vrf', 'red')->{v3}, 'red',
    'An index whose length prefix is wrong names no context');
}

sub snmp_context__vrf_default__nothing : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache());
  is($info->snmp_context('vrf', 'default'), undef, 'default: nothing');
  is($info->snmp_context('vrf', q()),       undef, 'empty name: nothing');
  is($info->snmp_context('vrf'),            undef, 'no name: nothing');
}

# NX-OS 9000v shape: the default context map lists the VLAN 1 contexts with no
# VRF, and one context per VRF named like it.
sub _vrf_list_cache {
  return _vrf_context_cache(
    map { $_ => $_ } qw/red blue grey green/);
}

sub vrf_instances : Tests(8) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_list_cache());
  my $instances = $info->vrf_instances();
  cmp_deeply([sort keys %$instances], [qw/blue default green grey red/],
    'Each non-empty mapped VRF name, and default');
  foreach my $name (qw/red blue grey green/) {
    is($instances->{$name}{sources}{list}, 'CISCO-CONTEXT-MAPPING-MIB',
      "$name is listed by the context map");
  }
  is($instances->{red}{contexts}[0]{v3}, 'red', 'The context is the name');
  ok(!exists $instances->{'vlan-1'} && !exists $instances->{q()} &&
    !exists $instances->{1}, 'Empty-valued rows are never instances');
  is($instances->{red}{listed_by}, 'device', 'Listed by the device');
}

sub vrf_instances__context_map_value_default__never_an_instance : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache(red => 'red', 'ctx-d' => 'default'));
  my $instances = $info->vrf_instances();
  cmp_deeply([sort keys %$instances], [qw/default red/],
    'A context mapped to default adds no instance');
  cmp_deeply($instances->{default}{contexts}, [{kind => 'none'}],
    'default keeps the default context');
  is($info->snmp_context('vrf', 'default'), undef,
    'default has no context to switch to');
}

sub vrf_instances_complete__context_map_walked__is_1 : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_list_cache());
  is($info->vrf_instances_complete(), 1,
    'A complete context map walk lists every VRF');
}

sub vrf_instances_complete__context_map_partial__is_0 : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_list_cache());
  $info->{walk_status}{vrf_name} = {complete => 0, reason => 'timeout'};
  is($info->vrf_instances_complete(), 0, 'A partial context map walk');
}

sub vrf_instances__cisco_vrf_mib_rows__context_map_still_listed : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  my $cache = _vrf_list_cache();
  $cache->{_vrf_cv_name} = 1;
  $cache->{_vrf_cv_if}   = 1;
  $cache->{store}{vrf_cv_name} = {1 => 'amber'};
  $cache->{store}{vrf_cv_if}   = {'1.2' => 'active'};
  $info->cache($cache);
  my $instances = $info->vrf_instances();
  cmp_deeply([sort keys %$instances], [qw/blue default green grey red/],
    'The context map lists; CISCO-VRF-MIB adds nothing');
  is($instances->{red}{sources}{list}, 'CISCO-CONTEXT-MAPPING-MIB',
    'The context map is the source');
  ok(!exists $instances->{red}{sources}{members},
    'CISCO-VRF-MIB holds no membership here');
  ok(!exists $info->walk_status()->{vrf_cv_if},
    'CISCO-VRF-MIB interfaces are not walked');
}

sub vrf_instances__mpls_rows_present__ignore_context_map : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  my $cache = _vrf_list_cache();
  $cache->{_vrf_l3vpn_descr} = 1;
  $cache->{store}{vrf_l3vpn_descr} = {'3.114.101.100' => q()};
  $info->cache($cache);
  my $instances = $info->vrf_instances();
  cmp_deeply([sort keys %$instances], [qw/default red/],
    'Only the MPLS-L3VPN row is listed');
  is($instances->{red}{sources}{list}, 'MPLS-L3VPN-STD-MIB',
    'Listed by MPLS-L3VPN-STD-MIB');
  ok(!exists $instances->{blue}, 'The context map adds nothing');
}

sub vrf_name__unchanged : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache(red => 'red'));
  cmp_deeply($info->vrf_name(), {
      _context_index('vlan-1') => '',
      _context_index('1')      => '',
      _context_index('red')    => 'red',
    },
    'The raw context map, as served');
}

# Ports of the VRF interfaces on an NX-OS 9000v: red holds two, as does blue
my %NX_PORT = (
  red_a  => 436207616,
  blue_a => 436208128,
  red_b  => 436208640,
  blue_b => 436209152,
  green  => 436209664,
);
my $NX_PFX = '.1.3.6.1.2.1.4.32.1.5';

# The index arcs of an IPv6 address written as eight hex groups
sub _v6_arcs {
  my $ip = shift;
  return join('.', unpack('C*', pack('n8', map { hex } split /:/, $ip)));
}

sub _nx_mac { return pack('C6', 2, 0, 0, 0, 0, shift) }

# The neighbor rows NX-OS serves on one VRF port, in any context: a
# global, an EUI-64 and a link-local IPv6 neighbor. $net is the third
# group of the port's prefix.
sub _nx_port_neighbors {
  my ($port, $net, $mac) = @_;
  my $eui = sprintf('%x', 0x200 + $mac);
  return map { ("$port.2.16." . _v6_arcs($_) => _nx_mac($mac)) } (
    "2001:db8:$net:0:0:0:0:2",
    "2001:db8:$net:0:0:ff:fe00:$eui",
    'fe80:0:0:0:0:0:0:2',
  );
}

# Address tables of the context: ipAddressTable rows by type, length and
# octets, with the RowPointer form NX-OS serves, and ipAdEntTable rows
sub _nx_addresses {
  my @rows = @_;
  my (%index, %type, %prefix, %adent, %mask);
  foreach my $row (@rows) {
    my ($port, $ip, $len) = @$row;
    my ($iid, $pointer);
    if ($ip =~ /:/) {
      my $arcs = _v6_arcs($ip);
      ($iid, $pointer) = ("2.16.$arcs", "$NX_PFX.$port.2.$arcs.$len");
    }
    else {
      (my $net = $ip) =~ s/\.\d+$/.0/;
      ($iid, $pointer) = ("1.4.$ip", "$NX_PFX.$port.1.$net.$len");
      $adent{$ip} = $port;
      $mask{$ip}  = '255.255.255.0';
    }
    $index{$iid}  = $port;
    $type{$iid}   = 'unicast';
    $prefix{$iid} = $pointer;
  }
  return (
    new_ip_index   => \%index,
    new_ip_type    => \%type,
    new_ip_prefix  => \%prefix,
    old_ip_index   => \%adent,
    old_ip_netmask => \%mask,
  );
}

# The session's SNMPv3 context, as a caller switches it
sub _nx_enter_context {
  my ($info, $context) = @_;
  $info->session()->{Version} = 3;
  $info->session()->{Context} = $context;
  return;
}

# NX-OS 9000v, red context: red's two ports hold 10.10.10.1/24, 10.11.0.1/24 and
# 2001:db8:10::1/64, 2001:db8:11::1/64; two ARP and six IPv6 neighbors
sub _nx_red_cache {
  my ($red_a, $red_b) = @NX_PORT{qw/red_a red_b/};
  my $cache = _vrf_list_cache();
  my %store = (
    _nx_addresses(
      [$red_a, '10.10.10.1', 24], [$red_b, '10.11.0.1', 24],
      [$red_a, '2001:db8:10:0:0:0:0:1', 64],
      [$red_b, '2001:db8:11:0:0:0:0:1', 64],
    ),
    at_paddr   => {
      "$red_a.10.10.10.2" => _nx_mac(1),
      "$red_b.10.11.0.2"  => _nx_mac(3),
    },
    at_netaddr => {
      "$red_a.10.10.10.2" => '10.10.10.2',
      "$red_b.10.11.0.2"  => '10.11.0.2',
    },
    ip_n2p_phys_addr => {
      "$red_a.1.4.10.10.10.2" => _nx_mac(1),
      "$red_b.1.4.10.11.0.2"  => _nx_mac(3),
      _nx_port_neighbors($red_a, 10, 1),
      _nx_port_neighbors($red_b, 11, 3),
    },
  );
  $cache->{store} = {%{$cache->{store}}, %store};
  $cache->{"_$_"} = 1 for keys %store;
  return $cache;
}

# NX-OS 9000v, default context: no address row, and the IPv6 neighbors of every VRF
# port, which the default context serves although no port is its own
sub _nx_default_cache {
  my $cache = _vrf_list_cache();
  my %store = (
    _nx_addresses(),
    at_paddr         => {},
    at_netaddr       => {},
    ip_n2p_phys_addr => {
      _nx_port_neighbors($NX_PORT{red_a},  10, 1),
      _nx_port_neighbors($NX_PORT{blue_a}, 10, 2),
      _nx_port_neighbors($NX_PORT{red_b},  11, 3),
      _nx_port_neighbors($NX_PORT{blue_b}, 12, 3),
      _nx_port_neighbors($NX_PORT{green},  13, 4),
      "$NX_PORT{blue_b}.2.16." . _v6_arcs('fe80:0:0:0:0:ff:fe00:203')
        => _nx_mac(3),
    },
  );
  $cache->{store} = {%{$cache->{store}}, %store};
  $cache->{"_$_"} = 1 for keys %store;
  return $cache;
}

sub i_vrf : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_red_cache());
  _nx_enter_context($info, 'red');
  cmp_deeply(scalar $info->i_vrf(),
    {$NX_PORT{red_a} => 'red', $NX_PORT{red_b} => 'red'},
    'The ports holding an address in the red context');
}

sub i_vrf__default_context__default_ports_only : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_default_cache());
  cmp_deeply(scalar $info->i_vrf(), {},
    'No port holds an address in the default context');
}

sub vrf_neighbors__default_context__drops_leaked_ipv6 : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_default_cache());
  is(scalar keys %{$info->ipv6_n2p_mac()}, 16,
    'The default context serves every VRF port\'s IPv6 neighbors');
  cmp_deeply($info->vrf_neighbors('default'), {},
    'None of them is on a port of the default instance');
}

sub vrf_neighbors__red_context__red_rows : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_red_cache());
  _nx_enter_context($info, 'red');
  $info->{store}{ip_n2p_phys_addr}{"$NX_PORT{blue_a}.2.16."
      . _v6_arcs('2001:db8:10:0:0:0:0:2')} = _nx_mac(2);
  my $rows = $info->vrf_neighbors('red');
  my @rows = values %$rows;
  is(scalar @rows, 8, 'Eight neighbor rows, a row on a blue port dropped');
  is(scalar(grep { $_->{family} eq 'ipv4' } @rows), 2, 'Two are IPv4');
  is(scalar(grep { $_->{family} eq 'ipv6' } @rows), 6, 'Six are IPv6');
  cmp_deeply([sort map { $_->{ifindex} } @rows],
    [($NX_PORT{red_a}) x 4, ($NX_PORT{red_b}) x 4],
    'All on red ports');
}

sub vrf_neighbors__wrong_context__error : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_red_cache());
  _nx_enter_context($info, 'blue');
  is($info->vrf_neighbors('red'), undef, 'No rows from blue\'s context');
  like($info->error(),
    qr/vrf_neighbors\(\) reads instance 'red' from its own context, but this session is in context 'blue'\. Switch with snmp_context\('vrf', 'red'\) first\./,
    'The error names both contexts and the switch');
}

sub i_vrf__context_no_instance_has__error : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_red_cache());
  _nx_enter_context($info, 'zzz');
  is(scalar $info->i_vrf(), undef, 'No ports for an unclaimed context');
  like($info->error(),
    qr/i_vrf\(\) maps the ports of the instance whose context this session is in, but no instance in vrf_instances\(\) has the context 'zzz'\. Switch to the context snmp_context\('vrf'\) gives for a name vrf_instances\(\) lists\./,
    'The error names the context and the way to a listed one');
}

sub vrf_neighbors__default_name_in_vrf_context__error : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_red_cache());
  _nx_enter_context($info, 'red');
  is($info->vrf_neighbors('default'), undef,
    'No rows of red\'s context under the name default');
  like($info->error(),
    qr/vrf_neighbors\(\) reads instance 'default' from the default context on this device\. This session is in context 'red'\. Call update\(\) back to the default context first\./,
    'The error names the context and the way back');
}

# NX-OS 9000v, green context: one IPv6 address, and its connected and host routes
sub vrf_subnets__green_context__ipv6_only : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  my $port   = $NX_PORT{green};
  my ($net, $own, $peer)
    = map { _v6_arcs("2001:db8:13:0:0:0:0:$_") } 0, 1, 2;
  my %proto = (
    "2.16.$net.64.2.0.0.2.16.$own"   => 'local',
    "2.16.$own.128.2.0.0.2.16.$own"  => 'local',
    "2.16.$peer.128.2.0.0.2.16.$peer" => 'other',
  );
  my $cache = _vrf_list_cache();
  my %store = (
    _nx_addresses([$port, '2001:db8:13:0:0:0:0:1', 64]),
    vrf_cidr_proto => \%proto,
    vrf_cidr_if    => {map { $_ => $port } keys %proto},
  );
  $cache->{store} = {%{$cache->{store}}, %store};
  $cache->{"_$_"} = 1 for keys %store;

  $info->clear_cache();
  $info->cache($cache);
  _nx_enter_context($info, 'green');
  my $subnets = $info->vrf_subnets('green');
  cmp_deeply([keys %$subnets],
    ['2001:0db8:0013:0000:0000:0000:0000:0000/64'],
    'The one IPv6 subnet, no host route');
  is($subnets->{(keys %$subnets)[0]}{family}, 'ipv6', 'Family ipv6');
}

sub snmp_context__vlan_and_mst__by_community_suffix : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nxos_mst_cache(qw/mst-0 mst-1/));
  cmp_deeply($info->snmp_context('vlan', 10),
    {kind => 'vlan', id => 10, v2c => '%s@10', v3 => 'vlan-10'}, 'vlan');
  cmp_deeply($info->snmp_context('mst', 1),
    {kind => 'mst', id => 1, v2c => '%s@mst-1', v3 => 'mst-1'}, 'mst');
  is($info->snmp_context('mst', 2), undef, 'unlisted mst');
}

sub context_kinds : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  cmp_deeply($info->context_kinds('stp'), ['vlan', 'mst'],
    'STP trees in VLAN and MST contexts');
  cmp_deeply($info->context_kinds('fdb'), ['vlan'], 'FDB in VLAN contexts');
}

sub stp_trees : Tests(7) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(
    _nxos_cache(type => 'rapidPvstPlus', roles => [qw/10.1 10.2 20.1 20.2/]));
  my $trees = $info->stp_trees();
  cmp_deeply([sort keys %$trees], [qw/vlan.10 vlan.20/],
    'Rapid-PVST+: trees from the role table');
  cmp_deeply($trees->{'vlan.10'}{contexts},
    [{kind => 'vlan', id => 10, v2c => '%s@10', v3 => 'vlan-10'}],
    'VLAN 10 read by suffix or SNMPv3');
  is($trees->{'vlan.10'}{root}, undef,
    'No root served in the default context');
  is($trees->{'vlan.10'}{measured}, 1, 'NX-OS Rapid-PVST+ is measured');

  $info->clear_cache();
  $info->cache(_nxos_mst_cache(qw/mst-0 mst-1 mst-2/));
  $trees = $info->stp_trees();
  cmp_deeply(
    [@{$trees->{'cist.0'}}{qw/contexts ports_complete/}],
    [[{kind => 'mst', id => 0, v2c => '%s@mst-0', v3 => 'mst-0'}], 0],
    'CIST read in mst-0; whether it maps ports to ifIndex is unmeasured');
  cmp_deeply([map { $_->{v3} } @{$trees->{'msti.1'}{contexts}}],
    [qw/mst-1 vlan-10/], 'MSTI 1: its own context first, then VLAN 10');

  $info->clear_cache();
  $info->cache(_nxos_mst_cache());
  cmp_deeply(
    [@{$info->stp_trees()->{'cist.0'}}{qw/contexts ports_complete/}],
    [[{kind => 'none'}], 0],
    'Without mst-0 the CIST falls back to the default context');
}

sub vrf_instances_complete__vlan_contexts_only__is_1 : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_context_cache());
  cmp_deeply([keys %{$info->vrf_instances()}], ['default'],
    'Only VLAN contexts mapped: default only');
  is($info->vrf_instances()->{default}{sources}{list},
    'CISCO-CONTEXT-MAPPING-MIB', 'The context map lists default');
  is($info->vrf_instances_complete(), 1, 'None configured');
  ok(!exists $info->vrf_instances(['red'])->{red},
    'Caller names add nothing');
}

# snmpCommunityTable as NX-OS serves it: the name only on the session's own
# row, the context on every row. Indexes are length-prefixed decimal strings.
my %NX_COMMUNITY_ROW = (
  'public'       => ['9.45.49.50.51.52.53.54.55.56', q()],
  'public-red'   => ['9.45.50.51.52.53.54.55.56.57', 'red'],
  'public-blue'  => ['9.45.51.52.53.54.55.56.57.48', 'blue'],
  'public-green' => ['9.45.52.53.54.55.56.57.48.49', 'green'],
  'public-grey'  => ['9.45.53.54.55.56.57.48.49.50', 'grey'],
);

sub _nx_community_cache {
  my ($community, $cache) = @_;
  $cache ||= _vrf_list_cache();
  my (%names, %contexts);
  foreach my $own (keys %NX_COMMUNITY_ROW) {
    my ($index, $context) = @{$NX_COMMUNITY_ROW{$own}};
    $names{$index}    = $own eq $community ? $own : q();
    $contexts{$index} = $context;
  }
  $cache->{store}{vrf_comm_name}    = \%names;
  $cache->{store}{vrf_comm_context} = \%contexts;
  $cache->{_vrf_comm_name}          = 1;
  $cache->{_vrf_comm_context}       = 1;
  return $cache;
}

sub _nx_enter_community {
  my ($info, $community) = @_;
  $info->{args}{Community}         = 'public';
  $info->session()->{Version}      = 2;
  $info->session()->{Community}    = $community;
  return;
}

sub _vrf_community_context__mapped_community__returns_its_context : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public-red'));
  _nx_enter_community($info, 'public-red');
  is($info->_vrf_community_context(), 'red',
    'The context of the row carrying the session community');
}

sub _vrf_community_context__default_community__returns_empty : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public'));
  _nx_enter_community($info, 'public');
  is($info->_vrf_community_context(), q(),
    'The default community maps to the default context');
}

sub _vrf_community_context__no_matching_row__undef : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public-red'));
  _nx_enter_community($info, 'public-other');
  is($info->_vrf_community_context(), undef, 'No row equals the community');

  $info->clear_cache();
  $info->cache(_vrf_list_cache());
  $info->{store}{vrf_comm_name} = undef;
  _nx_enter_community($info, 'public-red');
  is($info->_vrf_community_context(), undef, 'The table is not served');
}

sub _vrf_community_context__v3__undef_without_walking : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_vrf_list_cache());
  _nx_enter_context($info, 'red');
  my $walks = 0;
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::vrf_comm_name = sub { $walks++; return {} };
  is($info->_vrf_community_context(), undef, 'No answer over SNMPv3');
  is($walks, 0, 'The community table was not walked');
}

sub _vrf_session_context__mapped_community__follows_session : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache(q(public)));
  _nx_enter_community($info, q(public));
  is($info->_vrf_session_context(), q(), q(The default session));
  $info->clear_cache();
  $info->cache(_nx_community_cache('public-red'));
  _nx_enter_community($info, 'public-red');
  is($info->_vrf_session_context(), 'red', 'A red session');
  $info->clear_cache();
  $info->cache(_nx_community_cache('public'));
  _nx_enter_community($info, 'public');
  is($info->_vrf_session_context(), q(), 'The default session after update()');
}

sub vrf_neighbors__mapped_community_red__reads_red : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public-red', _nx_red_cache()));
  _nx_enter_community($info, 'public-red');
  my @rows = values %{$info->vrf_neighbors('red')};
  is(scalar @rows, 8, 'Eight red neighbor rows');
  cmp_deeply([sort map { $_->{ifindex} } @rows],
    [($NX_PORT{red_a}) x 4, ($NX_PORT{red_b}) x 4], 'All on red ports');
}

sub vrf_neighbors__mapped_community_red__default_throws : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public-red', _nx_red_cache()));
  _nx_enter_community($info, 'public-red');
  is($info->vrf_neighbors('default'), undef, 'No default rows over red');
  like($info->error(),
    qr/reads instance 'default' from the default context.*in context 'red'/s,
    'The error names the context');
}

sub vrf_instances__mapped_community__throws_not_default : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public-red'));
  _nx_enter_community($info, 'public-red');
  is($info->vrf_instances(), undef, 'The list is refused over red');
  like($info->error(), qr/only the default context.*context 'red'/s,
    'The error names the default context');
}

sub vrf_instances__default_community__lists : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  $info->clear_cache();
  $info->cache(_nx_community_cache('public'));
  _nx_enter_community($info, 'public');
  ok($info->vrf_instances()->{red}, 'The default community lists the VRFs');
}

# Shaped like the lab NX-OS recording: vPC domain 1, Po10 static
sub _prime_vpc {
  my ($test, %extra) = @_;

  $test->{info}->clear_cache();
  my %store = (
    vpc_role           => {1 => 'primary'},
    vpc_system_mac     => {1 => pack('H*', '002304eebe01')},
    vpc_keepalive_peer => {1 => pack('C4', 10, 0, 0, 2)},
    vpc_keepalive_stat => {1 => 'alive'},
    vpc_peer_link      => {1 => 369098752},
    vpc_host_link_if   => {'1.10' => 369098761, '1.20' => 369098771},
    vpc_host_link_stat => {'1.10' => 'up',      '1.20' => 'downStar'},
    pagpGroupIfIndex   => {369098500 => 369098761, 369098501 => 369098761},
    %extra,
  );
  $test->{info}->cache({
    (map { ('_' . $_) => 1 } keys %store),
    '_layers' => 70,
    store     => \%store,
  });
  return;
}

sub mlag_domains : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'mlag_domains');
  $test->_prime_vpc();
  cmp_deeply(
    $test->{info}->mlag_domains(),
    {
      1 => {
        kind       => 'vpc',
        system_mac => '00:23:04:ee:be:01',
        role       => 'primary',
        peer       => '10.0.0.2',
        peer_link  => 369098752,
        status     => 'alive',
        sources    => {
          system_mac => 'CISCO-VPC-MIB::cVpcSystemOperMacAddress',
          role       => 'CISCO-VPC-MIB::cVpcRoleStatus',
          peer       => 'CISCO-VPC-MIB::cVpcPeerKeepAliveDestAddr',
          peer_link  => 'CISCO-VPC-MIB::cVpcStatusPeerLinkIfIndex',
          status     => 'CISCO-VPC-MIB::cVpcPeerKeepAliveStatus',
        },
      }
    },
    'vPC domain 1 record'
  );
}

sub mlag_domains__empty_keepalive_peer__peer_not_served : Tests(2) {
  my $test = shift;

  $test->_prime_vpc(vpc_keepalive_peer => {1 => ''});
  my $domain = $test->{info}->mlag_domains()->{1};
  ok(!defined $domain->{peer}, 'Empty peer address is not served');
  ok(!exists $domain->{sources}{peer}, '... and has no source');
}

sub mlag_domains__peer_link_ifindex_zero__peer_link_not_served : Tests(2) {
  my $test = shift;

  $test->_prime_vpc(vpc_peer_link => {1 => 0});
  my $domain = $test->{info}->mlag_domains()->{1};
  ok(!defined $domain->{peer_link}, 'Peer link ifIndex 0 is not served');
  ok(!exists $domain->{sources}{peer_link}, '... and has no source');
}

sub lag_groups__vpc_host_link__adds_mc : Tests(3) {
  my $test = shift;

  $test->_prime_vpc();
  my $groups = $test->{info}->lag_groups();
  cmp_deeply(
    $groups->{369098761}{mc},
    {kind => 'vpc', group => 10, domain => 1, state => 'up'},
    'Host link 10 gives mc'
  );
  is($groups->{369098761}{sources}{mc},
    'CISCO-VPC-MIB::cVpcStatusHostLinkIfIndex', '... and names its source');
  is($groups->{369098771}{mc}{state}, 'downStar',
    'A host link with no members still gets a record');
}

sub lag_groups__vpc_peer_link__marked : Tests(2) {
  my $test = shift;

  $test->_prime_vpc();
  my $groups = $test->{info}->lag_groups();
  is($groups->{369098752}{peer_link}, 1, 'Peer link channel marked');
  ok(!exists $groups->{369098761}{peer_link},
    'A host link is not marked as the peer link');
}

sub lag_groups__static_vpc__record_without_lacp : Tests(3) {
  my $test = shift;

  $test->_prime_vpc();
  my $record = $test->{info}->lag_groups()->{369098761};
  is($record->{lacp}, 0, 'Static vPC channel: lacp 0');
  is($record->{partner_system}, undef, '... with no partner');
  is($record->{mc}{group}, 10, '... and mc set');
}

sub agg_ports__nexus__unchanged : Tests(2) {
  my $test = shift;

  $test->_prime_vpc();
  my $expected = SNMP::Info::CiscoAgg::agg_ports($test->{info});
  cmp_deeply($test->{info}->agg_ports(), $expected,
    'agg_ports equals CiscoAgg agg_ports');
  cmp_deeply(
    $expected,
    {369098500 => 369098761, 369098501 => 369098761},
    '... and lists the static channel members'
  );
}

# Shaped from an NX-OSv 10.6(2) VXLAN EVPN leaf: cnvoVNetTable is indexed
# nve instance.VNI, and an L3 VNI's VLAN is its SVI VLAN
sub _vxlan_cache {
  my %arg = @_;
  return {
    '_layers'      => 70,
    '_description' => 'Cisco NX-OS(tm) Nexus9000 C9300v, Software (NXOS'
      . ' 64-bit), Version 10.6(2), RELEASE SOFTWARE',
    '_id'            => '.1.3.6.1.4.1.9.12.3.1.3.1951',
    '_nve_vnis'      => $arg{vnis},
    '_vnet_vlan'     => 1,
    '_vnet_vni_type' => 1,
    'store'          => {
      'vnet_vlan' => {
        '1.10010' => 10, '1.10020' => 30, '1.12000' => 2000,
        '1.50001' => 3001,
      },
      'vnet_vni_type' => {
        '1.10010' => 'l2', '1.10020' => 'l2', '1.12000' => 'l2',
        '1.50001' => 'l3',
      },
    },
  };
}

sub l2_service_bindings__l2_vnis__one_vni_binding_each : Tests(1) {
  my $test = shift;

  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::_nve_vnet_row_exists = sub {1};

  $test->{info}->cache(_vxlan_cache(vnis => '10010,10020,12000,50001'));
  cmp_deeply(
    $test->{info}->l2_service_bindings(),
    {
      'vni.10010.10.0.' =>
        {vlan => 10, type => 'vni', id => 10010, ifindex => 0, instance => undef},
      'vni.10020.30.0.' =>
        {vlan => 30, type => 'vni', id => 10020, ifindex => 0, instance => undef},
      'vni.12000.2000.0.' => {
        vlan => 2000, type => 'vni', id => 12000, ifindex => 0,
        instance => undef
      },
    },
    'Each L2 VNI binds its VLAN, the L3 VNI is left out'
  );
}

sub l2_service_bindings__no_vnis_configured__table_never_walked : Tests(2) {
  my $test = shift;

  $test->{info}->cache(_vxlan_cache(vnis => '--'));
  my $walked = 0;
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::vnet_vlan     = sub { $walked++; {} };
  local *SNMP::Info::Layer3::Nexus::vnet_vni_type = sub { $walked++; {} };
  cmp_deeply($test->{info}->l2_service_bindings(), {}, 'No bindings');
  is($walked, 0, 'cnvoVNetTable is not walked when nve1 lists no VNI ("--")');
}

sub l2_service_bindings__vnis_configured__walks_by_getnext : Tests(2) {
  my $test = shift;

  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::_nve_vnet_row_exists = sub {1};

  $test->{info}->cache(_vxlan_cache(vnis => '10010-10020'));
  $test->{info}{BulkWalk} = 1;
  my @bulk;
  my $info = $test->{info};
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::vnet_vlan =
    sub { push @bulk, $info->{BulkWalk}; $info->{store}{vnet_vlan} };
  local *SNMP::Info::Layer3::Nexus::vnet_vni_type =
    sub { push @bulk, $info->{BulkWalk}; $info->{store}{vnet_vni_type} };
  $info->l2_service_bindings();
  cmp_deeply(\@bulk, [0, 0], 'Both columns are walked with bulkwalk off');
  is($info->{BulkWalk}, 1, 'Bulkwalk is restored afterwards');
}

sub l2_service_bindings__first_vni_row_missing__table_never_walked : Tests(3) {
  my $test = shift;

  $test->{info}->cache(_vxlan_cache(vnis => '10010,10020'));
  my ($walked, @probed) = (0);
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::_nve_vnet_row_exists
    = sub { push @probed, $_[1]; return };
  local *SNMP::Info::Layer3::Nexus::vnet_vlan     = sub { $walked++; {} };
  local *SNMP::Info::Layer3::Nexus::vnet_vni_type = sub { $walked++; {} };
  cmp_deeply($test->{info}->l2_service_bindings(), {}, 'No bindings');
  cmp_deeply(\@probed, [10010], 'The first listed VNI is probed');
  is($walked, 0, 'cnvoVNetTable is not walked when its row is missing');
}

{
  package Test::SNMP::Info::Layer3::Nexus::FakeSession;
  sub new { my ($class, %answer) = @_; return bless {%answer}, $class }
  sub get {
    my ($self, $oid) = @_;
    $self->{_gets}++;
    return $self->{$oid};
  }
}

sub nve_vnet_row_exists__exact_get__true_only_for_a_value : Tests(3) {
  my $test = shift;

  my $sess = Test::SNMP::Info::Layer3::Nexus::FakeSession->new(
    'cnvoVNetVlan.1.10010' => 10,
    'cnvoVNetVlan.1.10020' => 'NOSUCHINSTANCE',
  );
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::session = sub {$sess};
  ok($test->{info}->_nve_vnet_row_exists(10010), 'A row with a VLAN exists');
  ok(!$test->{info}->_nve_vnet_row_exists(10020), 'noSuchInstance is no row');
  ok(!$test->{info}->_nve_vnet_row_exists(10030), 'No answer is no row');
}

sub nve_vnet_row_exists__asked_twice__one_get : Tests(2) {
  my $test = shift;

  my $sess = Test::SNMP::Info::Layer3::Nexus::FakeSession->new(
    'cnvoVNetVlan.1.10010' => 10);
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::session = sub {$sess};
  $test->{info}->_nve_vnet_row_exists(10010) for 1 .. 2;
  is($sess->{_gets}, 1, 'The row is read once and remembered');
  $test->{info}->clear_cache();
  $test->{info}->_nve_vnet_row_exists(10010);
  is($sess->{_gets}, 2, 'clear_cache forgets the answer');
}

sub nve_exact_get__offline__sends_nothing : Tests(4) {
  my $test = shift;

  my $sess = Test::SNMP::Info::Layer3::Nexus::FakeSession->new(
    'cnvoVNetVlan.1.10010' => 10,
    'cnvoNvoConfiguredVni.1' => 'NOSUCHINSTANCE');
  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::session = sub {$sess};
  local $test->{info}{Offline} = 1;
  $test->{info}->cache(_vxlan_cache(vnis => undef));
  ok($test->{info}->_nve_vnet_row_exists(10010),
    'Offline with nothing saved trusts the cached columns');
  ok(!$test->{info}->_l2sb_vendor_none(),
    'Offline with nothing saved leaves an empty overlay unknown');
  ok(!$sess->{_gets}, 'Offline sends no GET');
  $test->{info}{_nve_vnet_row_10020} = 'NOSUCHINSTANCE';
  ok(!$test->{info}->_nve_vnet_row_exists(10020),
    'Offline uses a saved answer');
}

sub nve_exact_get__unblessed_session__no_get : Tests(1) {
  my $test = shift;

  no warnings 'redefine';
  local *SNMP::Info::Layer3::Nexus::session = sub { {} };
  ok(!$test->{info}->_nve_vnet_row_exists(10010),
    'A session that cannot send gives no row and does not die');
}

sub l2_service_bindings_complete__nve1_lists_no_vni__returns_1 : Tests(1) {
  my $test = shift;

  $test->{info}->cache(_vxlan_cache(vnis => '--'));
  is($test->{info}->l2_service_bindings_complete(), 1,
    'nve1 with no member VNI is a complete empty set');
}

sub l2_service_bindings_complete__overlay_answers__by_exception : Tests(3) {
  my $test = shift;

  my %expect = (NOSUCHINSTANCE => 1, NOSUCHOBJECT => undef, '' => undef);
  foreach my $answer (sort keys %expect) {
    $test->{info}->clear_cache();
    $test->{info}->cache(_vxlan_cache(vnis => undef));
    my $sess = Test::SNMP::Info::Layer3::Nexus::FakeSession->new(
      $answer ? ('cnvoNvoConfiguredVni.1' => $answer) : ());
    no warnings 'redefine';
    local *SNMP::Info::Layer3::Nexus::session = sub {$sess};
    is($test->{info}->l2_service_bindings_complete(), $expect{$answer},
      'ConfiguredVni ' . ($answer || 'no answer') . ' gives '
        . ($expect{$answer} // 'undef'));
  }
}

1;
