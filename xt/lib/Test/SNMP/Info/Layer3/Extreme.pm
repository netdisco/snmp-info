# Test::SNMP::Info::Layer3::Extreme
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

package Test::SNMP::Info::Layer3::Extreme;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::Extreme;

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
    '_layers' => 79,
    '_description' => 'ExtremeXOS version 12.3.4.12 v1234b12-patch1-6 by ',

    # EXTREME-BASE-MIB::summitX450-24x
    '_id'   => '.1.3.6.1.4.1.1916.2.65',
    'store' => {},
  };
  $test->{info}->cache($cache_data);
}

sub os : Tests(3) {
  my $test = shift;

  can_ok($test->{info}, 'os');
  is($test->{info}->os(), 'xos', q(ExtremeXOS description returns 'xos'));

  $test->{info}{_description}
    = 'Summit48 - Version 4.1.19 (Build 2) by Release_Master';
  is($test->{info}->os(), 'extremeware',
    q(ExtremeWare description returns 'extremeware'));
}

sub os_ver : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'os_ver');
  is($test->{info}->os_ver(), '12.3.4.12', q(ExtremeXOS version parsed));

  $test->{info}{_description}
    = 'Summit48 - Version 4.1.19 (Build 2) by Release_Master';
  is($test->{info}->os_ver(), '4.1.19', q(ExtremeWare version parsed));

  $test->{info}->clear_cache();
  is($test->{info}->os_ver(), undef,
    q(No description returns undef OS version));
}

sub _prime_vlan_names {
  my $test = shift;

  $test->{info}{'_ex_vlan_descr'} = 1;
  $test->{info}{'_ex_vlan_id'}    = 1;
  $test->{info}{'_qb_v_name'}     = 1;
  $test->{info}{store}{ex_vlan_descr} = {1000004 => 'Default', 1000007 => 'v10'};
  $test->{info}{store}{ex_vlan_id}    = {1000004 => 1, 1000007 => 10};
  $test->{info}{store}{qb_v_name}     = {1 => 'Default', 10 => 'v10'};
  return;
}

sub v_name : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'v_name');

  $test->_prime_vlan_names();
  cmp_deeply($test->{info}->v_name(), {1000004 => 'Default', 1000007 => 'v10'},
    q(extremeVlanIfTable names are keyed by VLAN ifIndex));

  $test->{info}{store}{ex_vlan_descr} = {};
  cmp_deeply($test->{info}->v_name(), {1 => 'Default', 10 => 'v10'},
    q(Without extremeVlanIfTable Q-BRIDGE names are used));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->v_name(), {}, q(No data returns empty hash));
}

sub v_index : Tests(4) {
  my $test = shift;

  can_ok($test->{info}, 'v_index');

  $test->_prime_vlan_names();
  cmp_deeply($test->{info}->v_index(), {1000004 => 1, 1000007 => 10},
    q(extremeVlanIfTable VLAN IDs are keyed by VLAN ifIndex));

  $test->{info}{store}{ex_vlan_descr} = {};
  $test->{info}{store}{ex_vlan_id}    = {};
  cmp_deeply($test->{info}->v_index(), {1 => 1, 10 => 10},
    q(Without extremeVlanIfTable Q-BRIDGE VLAN IDs are used));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->v_index(), {}, q(No data returns empty hash));
}

# EXOS 33.6.1.14: ports 1:1 and 1:2 are bridge ports 1 and 2. Port 1 is
# untagged in VLAN 10 and tagged in VLAN 20, port 2 is untagged in VLAN 1.
# No ifStackTable or extremeVlanEncapsIfTable.
sub _prime_qbridge_vlans {
  my $test = shift;

  $test->{info}{'_bp_index'}      = 1;
  $test->{info}{'_qb_i_vlan'}     = 1;
  $test->{info}{'_qb_v_egress'}   = 1;
  $test->{info}{'_qb_v_untagged'} = 1;
  $test->{info}{store}{bp_index}  = {1 => 1001, 2 => 1002};
  $test->{info}{store}{qb_i_vlan} = {1 => 10, 2 => 1};
  $test->{info}{store}{qb_v_egress}
    = {1 => pack('B*', '01'), 10 => pack('B*', '10'), 20 => pack('B*', '10')};
  $test->{info}{store}{qb_v_untagged}
    = {1 => pack('B*', '01'), 10 => pack('B*', '10'), 20 => pack('B*', '00')};
  $test->_serve_qbridge_lists();
  return;
}

# The setters read the lists of one VLAN from the device
sub _serve_qbridge_lists {
  my $test = shift;

  my $data = $test->{info}{sess}{Data} = {};
  foreach my $list (qw(Egress Untagged)) {
    $data->{"Q-BRIDGE-MIB::dot1qVlanStatic${list}Ports"}
      = $test->{info}{store}{'qb_v_' . lc $list};
  }
  return;
}

# ExtremeWare: VLAN interfaces 1000007 (VLAN 10) and 1000008 (VLAN 20) stack
# above ports, VLAN 20 through its encapsulation interface 5000
sub _prime_ifstack_vlans {
  my $test = shift;

  $test->{info}{'_ex_vlan_encap_tag'} = 1;
  $test->{info}{'_ifStackStatus'}     = 1;
  $test->{info}{store}{ex_vlan_encap_tag} = {5000 => 20};
  $test->{info}{store}{ifStackStatus} = {
    '1000007.1001' => 'active',
    '1000008.5000' => 'active',
    '5000.1002'    => 'active',
  };
  return;
}

# Records each set passed to the session as [leaf, iid, value]
sub _capture_sets {
  my $test = shift;

  my @sets;
  $test->{info}{sess}->mock(
    'set',
    sub {
      my ($session, $oid, $value) = @_;
      my ($leaf, $iid) = split(/\./, SNMP::translateObj($oid), 2);
      push @sets, [$leaf, $iid, $value];
      return 1;
    }
  );
  return \@sets;
}

sub set_i_vlan : Tests(7) {
  my $test = shift;

  can_ok($test->{info}, 'set_i_vlan');

  $test->_prime_qbridge_vlans();
  my $sets = $test->_capture_sets();
  ok($test->{info}->set_i_vlan(10, 1002),
    q(Without ifStack VLAN tables setting untagged VLAN succeeds));
  cmp_deeply($sets, [['dot1qPvid', 2, 10]],
    q(Untagged VLAN is set through dot1qPvid on the bridge port));

  @$sets = ();
  $test->_prime_qbridge_vlans();
  $test->{info}->set_i_vlan(20, 1001);
  cmp_deeply(
    $sets,
    [
      ['dot1qVlanStaticEgressPorts', 20, pack('B*', '00')],
      ['dot1qPvid', 1, 20],
    ],
    q(VLAN tagged on the port is removed from the egress list before PVID)
  );

  @$sets = ();
  $test->_prime_qbridge_vlans();
  ok(!defined $test->{info}->set_i_vlan(10, 1003),
    q(ifIndex that is not a bridge port returns undef));
  like($test->{info}->error(), qr/1003 is not a bridge port/,
    q(... and explains why));

  @$sets = ();
  $test->{info}->clear_cache();
  $test->_prime_ifstack_vlans();
  $test->{info}->set_i_vlan(20, 1001);
  cmp_deeply(
    $sets,
    [['ifStackStatus', '1000007.1001', 'destroy'],
     ['ifStackStatus', '1000008.1001', 'createAndGo']],
    q(With ifStack VLAN tables the ifStack method is still used)
  );
}

sub i_pvid : Tests(3) {
    my $test = shift;

    can_ok( $test->{info}, 'i_pvid' );

    $test->_prime_qbridge_vlans();
    is_deeply(
        $test->{info}->i_pvid(),
        { 1001 => 10, 1002 => 1 },
        'PVID of every port'
    );

    # Read back from the device after set_i_pvid
    $test->{info}{sess}{Data}{'Q-BRIDGE-MIB::dot1qPvid'} = { 1 => 20 };
    is( $test->{info}->i_pvid(1001)->{1001}, 20, 'PVID of one port' );
}

sub set_i_pvid : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'set_i_pvid');

  $test->_prime_qbridge_vlans();
  my $sets = $test->_capture_sets();
  ok($test->{info}->set_i_pvid(10, 1002),
    q(Without ifStack VLAN tables setting PVID succeeds));
  cmp_deeply($sets, [['dot1qPvid', 2, 10]],
    q(PVID is set through dot1qPvid on the bridge port));

  @$sets = ();
  $test->_prime_qbridge_vlans();
  ok(!defined $test->{info}->set_i_pvid(20, 1001),
    q(PVID of a VLAN tagged on the port returns undef));
  like($test->{info}->error(), qr/set_i_vlan/,
    q(... and points the caller at set_i_vlan));
}

sub set_add_i_vlan_tagged : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'set_add_i_vlan_tagged');

  $test->_prime_qbridge_vlans();
  my $sets = $test->_capture_sets();
  ok($test->{info}->set_add_i_vlan_tagged(20, 1002),
    q(Without ifStack VLAN tables adding a tagged VLAN succeeds));
  cmp_deeply($sets, [['dot1qVlanStaticEgressPorts', 20, pack('B*', '11')]],
    q(Bridge port is added to the VLAN egress list));

  @$sets = ();
  $test->_prime_qbridge_vlans();
  $_->{30} = 'NOSUCHINSTANCE' foreach values %{$test->{info}{sess}{Data}};
  ok(!defined $test->{info}->set_add_i_vlan_tagged(30, 1002),
    q(VLAN missing from the egress table returns undef));
  like($test->{info}->error(), qr/VLAN 30 does not exist/,
    q(... and says the VLAN must be created first));
}

sub set_remove_i_vlan_tagged : Tests(5) {
  my $test = shift;

  can_ok($test->{info}, 'set_remove_i_vlan_tagged');

  $test->_prime_qbridge_vlans();
  my $sets = $test->_capture_sets();
  ok($test->{info}->set_remove_i_vlan_tagged(20, 1001),
    q(Without ifStack VLAN tables removing a tagged VLAN succeeds));
  cmp_deeply($sets, [['dot1qVlanStaticEgressPorts', 20, pack('B*', '00')]],
    q(Bridge port is removed from the VLAN egress list));

  @$sets = ();
  $test->_prime_qbridge_vlans();
  ok(!defined $test->{info}->set_remove_i_vlan_tagged(10, 1001),
    q(Removing the untagged VLAN of the port returns undef));
  like($test->{info}->error(), qr/untagged/,
    q(... and says the VLAN is untagged on the port));
}

sub vlan_setters__cached_lists_out_of_date : Tests(2) {
  my $test = shift;

  $test->_prime_qbridge_vlans();
  my $sets = $test->_capture_sets();
  $test->{info}{sess}{Data}{'Q-BRIDGE-MIB::dot1qVlanStaticEgressPorts'}
    = {10 => pack('B*', '10'), 20 => pack('B*', '001')};
  $test->{info}->set_add_i_vlan_tagged(20, 1002);
  cmp_deeply($sets, [['dot1qVlanStaticEgressPorts', 20, pack('B*', '011')]],
    'set_add_i_vlan_tagged__cache_out_of_date__uses_the_served_list');

  @$sets = ();
  $test->{info}->set_i_vlan(20, 1001);
  cmp_deeply($sets, [['dot1qPvid', 1, 20]],
    'set_i_vlan__cache_out_of_date__uses_the_served_list');
}

sub _prime_stp {
  my ($test, %store) = @_;

  $test->{info}->clear_cache();
  $test->{info}->cache({
    (map { ('_' . $_) => 1 } keys %store), store => \%store,
  });
  return;
}

sub i_stp_state : Tests(6) {
  my $test = shift;

  can_ok($test->{info}, 'i_stp_state');

  $test->_prime_stp(
    dot1dStpPortState => {1 => 'forwarding', 3 => 'blocking',
      12 => 'forwarding'},
    bp_index    => {1 => 1001, 3 => 1003},
    stp_p_state => {'1.1001' => 'forwarding'},
  );
  cmp_deeply($test->{info}->i_stp_state(),
    {1001 => 'forwarding', 1003 => 'blocking'},
    q(BRIDGE-MIB port states are keyed by ifIndex, unmapped ports skipped));

  $test->_prime_stp(
    dot1dStpPortState => {},
    bp_index    => {1 => 1001, 3 => 1003},
    stp_p_state => {'1.1001' => 'forwarding', '1.1003' => 'blocking'},
  );
  cmp_deeply($test->{info}->i_stp_state(), {},
    q(Without BRIDGE-MIB STP the vendor table is not used));

  # Without dot1dBasePortIfIndex, bp_index falls back to an ifIndex
  # identity map, so a bridge port number is read as an ifIndex.
  $test->_prime_stp(
    dot1dStpPortState => {1 => 'forwarding', 2 => 'blocking'},
    bp_index => {},
    i_index  => {1 => 1, 1001 => 1001},
  );
  cmp_deeply($test->{info}->i_stp_state(), {1 => 'forwarding'},
    q(Without dot1dBasePortIfIndex a port number matching an ifIndex is kept));

  $test->_prime_stp(
    dot1dStpPortState => {1 => 'forwarding'},
    bp_index => {},
    i_index  => {1001 => 1001},
  );
  cmp_deeply($test->{info}->i_stp_state(), {},
    q(Without dot1dBasePortIfIndex a port number matching no ifIndex is skipped));

  $test->{info}->clear_cache();
  cmp_deeply($test->{info}->i_stp_state(), {}, q(No data returns empty hash));
}

# swC of a three-switch EXOS ring, one builder per protocol (MSTP, 802.1W,
# PVST+). MACs are synthetic: swA 0a, swB 0b, swC 0c.
sub _exos_bid {
    my ( $prio, $sw ) = @_;
    return pack( 'H*', $prio . '0200000000' . $sw );
}

sub _exos_cache {
    my %arg = @_;
    my ( %name, %tag, %mac, %root, %mode, %state, %dbridge, %dport );
    foreach my $inst ( sort keys %{ $arg{domains} } ) {
        my $d = $arg{domains}{$inst};
        $name{$inst} = $d->{name};
        $tag{$inst}  = $d->{tag};
        $mac{$inst}  = _exos_bid( '8000', '0c' );
        $root{$inst} = _exos_bid( @{ $d->{root} } );
        foreach my $if ( sort { $a <=> $b } keys %{ $d->{ports} } ) {
            my $p = $d->{ports}{$if};
            $mode{"$inst.$if"}    = $d->{mode};
            $state{"$inst.$if"}   = $p->[0];
            $dbridge{"$inst.$if"} = _exos_bid( @{ $p->[1] } );
            $dport{"$inst.$if"}   = pack( 'H*', '8002' );
        }
    }
    return {
        '_description' => 'ExtremeXOS (VM) version 33.6.1.14 33.6.1.14',
        '_dot1dStpVersion' => $arg{version},
        map( { ( "_$_" => 1 ) }
            qw/ex_stp_i_name ex_stp_i_tag ex_stp_i_mac stp_i_root
                ex_stp_p_mode stp_p_state stp_p_bridge stp_p_port
                ex_stp_vlan_mask ex_vlan_id/
        ),
        'store' => {
            'ex_stp_i_name'    => \%name,
            'ex_stp_i_tag'     => \%tag,
            'ex_stp_i_mac'     => \%mac,
            'stp_i_root'       => \%root,
            'ex_stp_p_mode'    => \%mode,
            'stp_p_state'      => \%state,
            'stp_p_bridge'     => \%dbridge,
            'stp_p_port'       => \%dport,
            'ex_stp_vlan_mask' => {
                map { ( $_ => pack( 'H*', 'c0' . '00' x 15 ) ) }
                    @{ $arg{vlan_rows} }
            },
            'ex_vlan_id' => { 1000004 => 1, 1000007 => 10, 1000008 => 20 },
        },
    };
}

sub _exos_mstp_cache {
    return _exos_cache(
        version   => 3,
        vlan_rows => [qw/1000004.1 1000007.2 1000008.3/],
        domains   => {
            1 => {
                name  => 's0', tag => 0, mode => 'dot1d',
                root  => [ '8000', '0b' ],
                ports => {
                    1001 => [ 'blocking',   [ '8000', '0a' ] ],
                    1002 => [ 'forwarding', [ '8000', '0b' ] ],
                },
            },
            2 => {
                name  => 's1', tag => 0, mode => 'dot1d',
                root  => [ '1000', '0a' ],
                ports => {
                    1001 => [ 'forwarding', [ '1000', '0a' ] ],
                    1002 => [ 'blocking',   [ '8000', '0b' ] ],
                },
            },
            3 => {
                name  => 's2', tag => 0, mode => 'dot1d',
                root  => [ '1000', '0b' ],
                ports => {
                    1001 => [ 'blocking',   [ '8000', '0a' ] ],
                    1002 => [ 'forwarding', [ '1000', '0b' ] ],
                },
            },
        },
    );
}

sub _exos_rstp_cache {
    return _exos_cache(
        version   => 2,
        vlan_rows => [qw/1000004.1 1000007.1 1000008.1/],
        domains   => {
            1 => {
                name  => 's0', tag => 0, mode => 'dot1d',
                root  => [ '1000', '0a' ],
                ports => {
                    1001 => [ 'forwarding', [ '1000', '0a' ] ],
                    1002 => [ 'blocking',   [ '2000', '0b' ] ],
                },
            },
        },
    );
}

sub _exos_pvst_cache {
    return _exos_cache(
        version   => 0,
        vlan_rows => [qw/1000004.1 1000007.2 1000008.3/],
        domains   => {
            1 => {
                name  => 's0', tag => 0, mode => 'dot1d',
                root  => [ '8000', '0b' ],
                ports => {
                    1001 => [ 'forwarding', [ '8000', '0b' ] ],
                    1002 => [ 'forwarding', [ '8000', '0c' ] ],
                },
            },
            2 => {
                name  => 's1', tag => 10, mode => 'pvstp',
                root  => [ '1000', '0a' ],
                ports => {
                    1001 => [ 'forwarding', [ '1000', '0a' ] ],
                    1002 => [ 'blocking',   [ '8000', '0b' ] ],
                },
            },
            3 => {
                name  => 's2', tag => 20, mode => 'pvstp',
                root  => [ '1000', '0b' ],
                ports => {
                    1001 => [ 'forwarding', [ '8000', '0c' ] ],
                    1002 => [ 'forwarding', [ '1000', '0b' ] ],
                },
            },
        },
    );
}

sub _exos_bid_rec {
    my ( $prio, $sw ) = @_;
    my $raw = join( ':', unpack( '(A2)*', $prio . '0200000000' . $sw ) );
    return {
        priority   => hex($prio) & 0xf000,
        sys_id_ext => hex($prio) & 0x0fff,
        mac        => '02:00:00:00:00:' . $sw,
        raw        => $raw
    };
}

sub stp_trees : Tests(14) {
    my $test = shift;

    can_ok( $test->{info}, 'stp_trees' );
    $test->{info}->cache( _exos_mstp_cache() );
    my $trees = $test->{info}->stp_trees();
    cmp_deeply( [ sort keys %$trees ],
        [qw/domain.1 domain.2 domain.3/], q(One tree per domain) );
    cmp_deeply(
        $trees->{'domain.2'},
        {   type           => 'domain',
            id             => 2,
            name           => 's1',
            protocol       => undef,
            measured       => 1,
            ports_complete => 1,
            contexts       => [ { kind => 'none' } ],
            bridge         => _exos_bid_rec( '8000', '0c' ),
            root           => _exos_bid_rec( '1000', '0a' ),
        },
        q(MSTI domain record)
    );
    is( $trees->{'domain.1'}{protocol}, undef,
        q(Several domains: device-wide version names no domain) );
    ok( !exists $trees->{'domain.1'}{vlan}, q(Untagged domain has no vlan) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_rstp_cache() );
    $trees = $test->{info}->stp_trees();
    cmp_deeply( [ keys %$trees ], ['domain.1'], q(802.1W has one domain) );
    is( $trees->{'domain.1'}{protocol}, 'rstp',
        q(One domain takes the version) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_pvst_cache() );
    $trees = $test->{info}->stp_trees();
    is( $trees->{'domain.1'}{protocol}, 'stp',
        q(s0 under PVST+: version 0 and 802.1D ports) );
    is( $trees->{'domain.2'}{protocol},
        'pvst', q(pvstp ports make s1 PVST+) );
    is( $trees->{'domain.2'}{vlan}, 10, q(s1 carries its tag) );
    is( $trees->{'domain.3'}{vlan}, 20, q(s2 carries its tag) );
    ok( !exists $trees->{'domain.1'}{vlan}, q(s0 tag 0 gives no vlan) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_mstp_cache() );
    $test->{info}->session()->{Context} = 'vlan-10';
    is( $test->{info}->stp_trees(), undef, q(Refused in a context) );
    like( $test->{info}->error(), qr/default context/,
        q(Error names the default context) );
}

sub stp_trees_complete : Tests(2) {
    my $test = shift;

    $test->{info}->cache( _exos_mstp_cache() );
    is( $test->{info}->stp_trees_complete(), 1, q(Every domain read) );

    $test->{info}->clear_cache();
    is( $test->{info}->stp_trees_complete(), 0, q(No domain table read) );
}

sub stp_trees_complete__list_walk_incomplete__returns_0 : Tests(2) {
    my $test = shift;
    my $info = $test->{info};

    $info->cache( _exos_mstp_cache() );
    is( $info->stp_trees_complete(), 1, q(Domain list complete) );

    delete $info->{_stp_trees};
    $test->incomplete_on_read( $info, 'ex_stp_i_name' );
    is( $info->stp_trees_complete(), 0, q(Domain list walk incomplete) );
}

sub stp_tree_ports : Tests(5) {
    my $test = shift;

    can_ok( $test->{info}, 'stp_tree_ports' );
    $test->{info}->cache( _exos_mstp_cache() );
    $test->{info}{_stp_p_enable} = 1;
    $test->{info}{store}{stp_p_enable} = { '2.1001' => 'true' };
    is( $test->{info}->stp_tree_ports('domain.2')->{1001}{enabled},
        1, q(extremeStpPortStpEnabled true gives enabled 1) );
    $test->{info}{store}{stp_p_enable} = {};
    my $port = sub {
        my ( $state, $prio, $sw ) = @_;
        return {
            tree_type         => 'domain',
            tree_id           => 2,
            state             => $state,
            role              => undef,
            role_raw          => undef,
            enabled           => undef,
            designated_bridge => _exos_bid_rec( $prio, $sw ),
            designated_port   =>
                { priority => 128, port => 2, raw => '80:02' },
        };
    };
    cmp_deeply(
        $test->{info}->stp_tree_ports('domain.2'),
        {   1001 => $port->( 'forwarding', '1000', '0a' ),
            1002 => $port->( 'blocking',   '8000', '0b' ),
        },
        q(Only domain 2's rows, keyed by ifIndex)
    );
    is( $test->{info}->stp_tree_ports('domain.9'), undef,
        q(Unknown key refused) );
    like( $test->{info}->error(), qr/no tree 'domain\.9'/,
        q(Error names the unknown key) );
}

sub stp_protocols : Tests(3) {
    my $test = shift;

    $test->{info}->cache( _exos_mstp_cache() );
    cmp_deeply( $test->{info}->stp_protocols(), ['mstp'], q(MSTP) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_rstp_cache() );
    $test->{info}{_dot1dStpVersion} = 'rstp';
    cmp_deeply( $test->{info}->stp_protocols(), ['rstp'],
        q(802.1W, enum label form) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_pvst_cache() );
    cmp_deeply( $test->{info}->stp_protocols(), [ 'stp', 'pvst' ],
        q(PVST+ with an 802.1D s0) );
}

sub hasMSTP : Tests(2) {
    my $test = shift;

    $test->{info}->cache( _exos_mstp_cache() );
    is( $test->{info}->hasMSTP(), 1, q(dot1dStpVersion 3) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_rstp_cache() );
    is( $test->{info}->hasMSTP(), 0, q(Not under 802.1W) );
}

sub hasRSTP : Tests(2) {
    my $test = shift;

    $test->{info}->cache( _exos_rstp_cache() );
    $test->{info}{_dot1dStpVersion} = 'rstp';
    is( $test->{info}->hasRSTP(), 1, q(dot1dStpVersion rstp label) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_mstp_cache() );
    is( $test->{info}->hasRSTP(), 0, q(Not under MSTP) );
}

sub hasPVST : Tests(2) {
    my $test = shift;

    $test->{info}->cache( _exos_pvst_cache() );
    is( $test->{info}->hasPVST(), 1, q(pvstp port mode) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_mstp_cache() );
    is( $test->{info}->hasPVST(), 0, q(No pvstp ports under MSTP) );
}

sub hasSTP : Tests(3) {
    my $test = shift;

    $test->{info}->cache( _exos_pvst_cache() );
    $test->{info}{_dot1dStpVersion} = 'stpCompatible';
    is( $test->{info}->hasSTP(), 1, q(802.1D s0, enum label form) );

    $test->{info}->clear_cache();
    $test->{info}->cache(
        _exos_cache(
            version   => 0,
            vlan_rows => [qw/1000007.2/],
            domains   => {
                2 => {
                    name  => 's1', tag => 10, mode => 'pvstp',
                    root  => [ '1000', '0a' ],
                    ports => { 1001 => [ 'forwarding', [ '1000', '0a' ] ] },
                },
            },
        )
    );
    is( $test->{info}->hasSTP(), 0, q(Every domain in PVST+ mode) );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_mstp_cache() );
    is( $test->{info}->hasSTP(), 0, q(Not under MSTP) );
}

sub stp_vlan_map : Tests(3) {
    my $test = shift;

    can_ok( $test->{info}, 'stp_vlan_map' );
    $test->{info}->cache( _exos_mstp_cache() );
    cmp_deeply(
        $test->{info}->stp_vlan_map(),
        { 1 => 'domain.1', 10 => 'domain.2', 20 => 'domain.3' },
        q(MSTP map, one VLAN per domain)
    );

    $test->{info}->clear_cache();
    $test->{info}->cache( _exos_rstp_cache() );
    cmp_deeply(
        $test->{info}->stp_vlan_map(),
        { 1 => 'domain.1', 10 => 'domain.1', 20 => 'domain.1' },
        q(802.1W map, every VLAN on s0)
    );
}

# EXOS 33.6 shape: VRs configured, yet MPLS-L3VPN-STD-MIB counts zero and
# lists no row
sub _prime_vrf_none_counted {
  my $test = shift;
  $test->{info}{$_} = 1 for qw/_vrf_l3vpn_rd _vrf_l3vpn_descr
    _vrf_l3vpn_oper _vrf_l3vpn_rt _vrf_l3vpn_if/;
  $test->{info}{store}{$_} = {} for
    qw/vrf_l3vpn_rd vrf_l3vpn_descr vrf_l3vpn_oper vrf_l3vpn_rt vrf_l3vpn_if/;
  $test->{info}{_vrf_configured} = 0;
  return;
}

sub vrf_instances_complete : Tests(2) {
  my $test = shift;

  $test->_prime_vrf_none_counted();
  is($test->{info}->vrf_instances_complete(),
    undef, q(EXOS zero configured count reads unsupported, not none));
  cmp_deeply([keys %{$test->{info}->vrf_instances()}],
    ['default'], q(Only default is listed));
}

sub vrf_instances_complete__exos_caller_names__is_0 : Tests(1) {
  my $test = shift;

  $test->_prime_vrf_none_counted();
  is($test->{info}->vrf_instances_complete(['vr-red']),
    0, q(A caller name still reads incomplete));
}

sub vrf_instances_complete__not_exos__unchanged : Tests(1) {
  my $test = shift;

  $test->_prime_vrf_none_counted();
  $test->{info}{_description} = 'Summit48si - Version 7.8.4b4';
  is($test->{info}->vrf_instances_complete(),
    1, q(ExtremeWare keeps the standard reading of a zero count));
}

# EXOS 33.6 with virtual routers red, blue, green and grey, as SNMPv3
# contexts. The address table is the same in every context. Routes and
# neighbors are scoped, and a VLAN's IPv4 route sits on a different ifIndex
# (the router interface) from its IPv6 address and neighbors. Each router
# interface is named for its VLAN and is at the chassis MAC; a VLAN
# interface has no MAC. IPv6 interface addresses are typed anycast(2).
my $PFX = '.1.3.6.1.2.1.4.32.1.5';
my $EXOS_MAC = pack('C6', 0x02, 0x00, 0x00, 0x00, 0x00, 0x0a);
my $EXOS_LINK_LOCAL = 'fe80:0:0:0:0:ff:fe00:a';
my @EXOS_ADDRESSES = (
  [1000005, '10.0.0.15',    24],  [1000011, '10.200.0.1', 24],
  [1000015, '10.201.0.1',   24],  [1000017, '10.202.0.1', 24],
  [1000020, '10.204.0.1',   32],  [1000022, '203.0.113.21', 32],
  [1000011, '2001:db8:0:0:0:0:0:1', 64],
  [1000015, '2001:db8:1:0:0:0:0:1', 64],
  [1000017, '2001:db8:2:0:0:0:0:1', 64],
  [1000019, '2001:db8:3:0:0:0:0:1', 64],
  [1000020, '2001:db8:4:0:0:0:0:1', 128],
  [1000011, $EXOS_LINK_LOCAL, 64],
);

# ifName; a router interface is "<vlan> rtif(<address>)"
my %EXOS_IF_NAMES = (
  1000005 => 'Mgmt',  1000006 => 'Mgmt rtif(10.0.0.15/24)',
  1000011 => 'red1',  1000012 => 'red1 rtif(10.200.0.1/24)',
  1000013 => 'blue1', 1000014 => 'blue1 rtif(10.200.0.1/24)',
  1000015 => 'red2',  1000016 => 'red2 rtif(10.201.0.1/24)',
  1000017 => 'blue2', 1000018 => 'blue2 rtif(10.202.0.1/24)',
  1000019 => 'green1',
  1000020 => 'greylo', 1000021 => 'greylo rtif(10.204.0.1/32)',
  1000022 => 'Lo',    1000023 => 'Lo rtif(203.0.113.21/32)',
);

sub _arcs {
  my $ip = shift;
  return $ip =~ /:/
    ? (2, 16, unpack('C*', pack('n8', map { hex } split /:/, $ip)))
    : (1, 4, split /\./, $ip);
}

sub _exos_address_store {
  my (%index, %type, %prefix);
  foreach my $row (@EXOS_ADDRESSES) {
    my ($port, $ip, $length) = @$row;
    my $iid = join '.', _arcs($ip);
    $index{$iid}  = $port;
    $type{$iid}   = $ip =~ /:/ ? 'anycast' : 'unicast';
    $prefix{$iid} = "$PFX.$port.$iid.$length";
  }
  return (new_ip_index => \%index, new_ip_type => \%type,
    new_ip_prefix => \%prefix);
}

# inetCidrRouteTable rows: [prefix, length, next hop, ifIndex, proto]
sub _exos_route_store {
  my (%if, %proto);
  foreach my $row (@_) {
    my ($prefix, $length, $hop, $port, $proto) = @$row;
    my @hop  = _arcs($hop);
    my @dest = _arcs($prefix);
    my $iid  = join '.', @dest, $length, 0, @hop;
    $if{$iid}    = $port;
    $proto{$iid} = $proto // 'local';
  }
  return (vrf_cidr_if => \%if, vrf_cidr_proto => \%proto);
}

# ipNetToPhysicalTable rows: [ifIndex, address, MAC octet]
sub _exos_neighbor_store {
  my %mac;
  foreach my $row (@_) {
    my ($port, $ip, $octet) = @$row;
    $mac{join '.', $port, _arcs($ip)} = pack('C6', 2, 0, 0, 0, 2, $octet);
  }
  return (ip_n2p_phys_addr => \%mac);
}

# ifName and ifPhysAddress are the same in every context
sub _exos_vrf_cache {
  my %store = (
    i_name => {%EXOS_IF_NAMES},
    i_mac  => {map { $_ => ($EXOS_IF_NAMES{$_} =~ /rtif/ ? $EXOS_MAC : q()) }
        keys %EXOS_IF_NAMES},
    @_,
  );
  my $cache = {
    '_layers'      => 78,
    '_description' =>
      'ExtremeXOS (Stack) version 33.6.1.7 by release-manager',
    '_id'          => '.1.3.6.1.4.1.1916.2.65',
    'store'        => \%store,
  };
  $cache->{"_$_"} = 1 for keys %store;
  return $cache;
}

my @RED_ROUTES = (
  ['10.200.0.0', 24, '10.200.0.1', 1000012],
  ['10.200.0.1', 32, '10.200.0.1', 1000012],
  ['10.201.0.0', 24, '10.201.0.1', 1000016],
  ['10.201.0.1', 32, '10.201.0.1', 1000016],
  ['2001:db8:0:0:0:0:0:0', 64,  '2001:db8:0:0:0:0:0:1', 1000011],
  ['2001:db8:0:0:0:0:0:1', 128, '2001:db8:0:0:0:0:0:1', 1000011],
  ['2001:db8:1:0:0:0:0:0', 64,  '2001:db8:1:0:0:0:0:1', 1000015],
  ['2001:db8:1:0:0:0:0:1', 128, '2001:db8:1:0:0:0:0:1', 1000015],
  ['fe80:0:0:0:0:0:0:0',   64,  $EXOS_LINK_LOCAL,       1000011],
);

my @BLUE_ROUTES = (
  ['10.200.0.0', 24, '10.200.0.1', 1000014],
  ['10.200.0.1', 32, '10.200.0.1', 1000014],
  ['10.202.0.0', 24, '10.202.0.1', 1000018],
  ['10.202.0.1', 32, '10.202.0.1', 1000018],
  ['2001:db8:0:0:0:0:0:0', 64,  '2001:db8:0:0:0:0:0:1', 1000013],
  ['2001:db8:0:0:0:0:0:1', 128, '2001:db8:0:0:0:0:0:1', 1000013],
  ['2001:db8:2:0:0:0:0:0', 64,  '2001:db8:2:0:0:0:0:1', 1000017],
  ['2001:db8:2:0:0:0:0:1', 128, '2001:db8:2:0:0:0:0:1', 1000017],
  ['fe80:0:0:0:0:0:0:0',   64,  $EXOS_LINK_LOCAL,       1000013],
);

my @GREY_ROUTES = (
  ['10.204.0.1',           32,  '10.204.0.1',           1000021],
  ['2001:db8:4:0:0:0:0:1', 128, '2001:db8:4:0:0:0:0:1', 1000020],
  ['fe80:0:0:0:0:0:0:0',   64,  $EXOS_LINK_LOCAL,       1000020],
);

my @DEFAULT_ROUTES = (['203.0.113.21', 32, '203.0.113.21', 1000023]);

# The default and grey contexts also serve red's IPv6 neighbor on red's
# port
my @LEAKED_RED_NEIGHBOR = ([1000011, '2001:db8:0:0:0:0:0:2', 1]);

sub _red_cache {
  return _exos_vrf_cache(
    _exos_address_store(), _exos_route_store(@RED_ROUTES),
    _exos_neighbor_store(
      [1000012, '10.200.0.2', 1], [1000016, '10.201.0.2', 3],
      [1000011, '2001:db8:0:0:0:0:0:2', 1],
      [1000011, 'fe80:0:0:0:0:0:0:2', 1],
      [1000011, 'fe80:0:0:0:0:ff:fe00:201', 1],
      [1000015, '2001:db8:1:0:0:0:0:2', 3],
      [1000015, 'fe80:0:0:0:0:0:0:2', 3],
      [1000015, 'fe80:0:0:0:0:ff:fe00:203', 3],
    ),
  );
}

sub _blue_cache {
  return _exos_vrf_cache(_exos_address_store(),
    _exos_route_store(@BLUE_ROUTES));
}

sub _grey_cache {
  return _exos_vrf_cache(_exos_address_store(),
    _exos_route_store(@GREY_ROUTES),
    _exos_neighbor_store(@LEAKED_RED_NEIGHBOR));
}

sub _default_cache {
  return _exos_vrf_cache(_exos_address_store(),
    _exos_route_store(@DEFAULT_ROUTES),
    _exos_neighbor_store(@LEAKED_RED_NEIGHBOR));
}

sub _enter_vr {
  my ($info, $context) = @_;
  $info->session()->{Version} = 3;
  $info->session()->{Context} = $context;
  return;
}

sub _use_cache {
  my ($test, $cache) = @_;
  $test->{info}->clear_cache();
  $test->{info}->cache($cache);
  return $test->{info};
}

sub context_kinds__vrf__xos_not_extremeware : Tests(3) {
  my $test = shift;
  my $info = $test->{info};

  cmp_deeply($info->context_kinds('vrf'), ['vrf'],
    'EXOS: one context per VR');
  is($info->context_kinds('stp'), undef, 'EXOS: no other feature has one');
  $info->{_description} = 'Summit48si - Version 7.8.4b4';
  is($info->context_kinds('vrf'), undef, 'ExtremeWare: none');
}

sub snmp_context__vrf__exos__v3_only : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  cmp_deeply($info->snmp_context('vrf', 'red'),
    {kind => 'vrf', id => 'red', v2c => undef, v3 => 'red'},
    'A VR is an SNMPv3 context of its name, with no v2c form');
  is($info->snmp_context('vrf', 'default'), undef, 'default has none');
  is($info->snmp_context('vrf', q()), undef, 'An empty name has none');
  is($info->snmp_context('vlan', 10), undef, 'Another kind has none');
}

sub vrf_instances__caller_names__listed_by_caller : Tests(7) {
  my $test = shift;

  $test->_prime_vrf_none_counted();
  my $instances = $test->{info}->vrf_instances([qw/red blue green grey/]);
  cmp_deeply([sort keys %$instances], [qw/blue default green grey red/],
    'The caller names and default');
  is($instances->{red}{listed_by}, 'caller', 'Listed by the caller');
  cmp_deeply($instances->{red}{contexts},
    [{kind => 'vrf', id => 'red', v2c => undef, v3 => 'red'}],
    'Each in the SNMPv3 context of its name');
  is($instances->{grey}{contexts}[0]{v3}, 'grey', 'grey too');
  is($test->{info}->vrf_instances_complete([qw/red blue green grey/]), 0,
    'A caller list is never complete');
  is($instances->{default}{listed_by}, 'device', 'default is the device\'s');
  is($test->{info}->vrf_instances_complete(), undef,
    'Without names the list stays unknown');
}

sub i_vrf__red_context__route_ports : Tests(3) {
  my $test = shift;
  my $info = _use_cache($test, _red_cache());

  _enter_vr($info, 'red');
  cmp_deeply(scalar $info->i_vrf(),
    {1000011 => 'red', 1000012 => 'red', 1000015 => 'red', 1000016 => 'red'},
    'The interfaces red\'s routes use, IPv6 and IPv4 ports both');
  is($info->error(), undef, 'No error');
  ok(!exists $info->{_vrf_instances}, 'No list is read in the context');
}

sub i_vrf__unknown_vr_context__no_ports : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _exos_vrf_cache(
    _exos_address_store(), _exos_route_store()));

  _enter_vr($info, 'purple');
  cmp_deeply(scalar $info->i_vrf(), {},
    'A VR the device lacks holds no port');
}

sub vrf_addresses__blue_context__not_reds : Tests(3) {
  my $test = shift;
  my $info = _use_cache($test, _blue_cache());

  _enter_vr($info, 'blue');
  my $rows = $info->vrf_addresses('blue');
  cmp_deeply([sort map { "$_->{ifindex} $_->{ip}" } values %$rows],
    ['1000017 10.202.0.1', '1000017 2001:0db8:0002:0000:0000:0000:0000:0001'],
    'Only the addresses on blue\'s route ports');
  ok(!(grep { $_->{ip} eq '10.200.0.1' } values %$rows),
    'Not red\'s 10.200.0.1');
  is(scalar(grep { $_->{ifindex} == 1000005 } values %$rows), 0,
    'Not the management port');
}

sub vrf_addresses__unknown_vr__empty : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _exos_vrf_cache(
    _exos_address_store(), _exos_route_store()));

  _enter_vr($info, 'purple');
  cmp_deeply($info->vrf_addresses('purple'), {}, 'No route, no address');
}

sub vrf_neighbors__red_context__both_families : Tests(3) {
  my $test = shift;
  my $info = _use_cache($test, _red_cache());

  _enter_vr($info, 'red');
  my @rows = values %{$info->vrf_neighbors('red')};
  my @vlan_one = map { "1000011 $_" }
    '2001:0db8:0000:0000:0000:0000:0000:0002',
    'fe80:0000:0000:0000:0000:0000:0000:0002',
    'fe80:0000:0000:0000:0000:00ff:fe00:0201';
  my @vlan_two = map { "1000015 $_" }
    '2001:0db8:0001:0000:0000:0000:0000:0002',
    'fe80:0000:0000:0000:0000:0000:0000:0002',
    'fe80:0000:0000:0000:0000:00ff:fe00:0203';
  cmp_deeply([sort map { "$_->{ifindex} $_->{ip}" } @rows],
    [sort '1000012 10.200.0.2', '1000016 10.201.0.2', @vlan_one, @vlan_two],
    'IPv4 on the router interfaces, IPv6 on the VLAN ones, as the CLI lists');
  is(scalar @rows, 8, 'Eight rows');
  is(scalar(grep { $_->{ip} eq '10.200.0.1' } @rows), 0,
    'None of the router\'s own addresses');
}

sub vrf_neighbors__unknown_vr__empty : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _exos_vrf_cache(
    _exos_address_store(), _exos_route_store(),
    _exos_neighbor_store([1000012, '10.200.0.2', 1])));

  _enter_vr($info, 'purple');
  cmp_deeply($info->vrf_neighbors('purple'), {}, 'A VR with no route');
}

sub vrf_subnets__blue_context__overlap_from_route : Tests(4) {
  my $test = shift;
  my $info = _use_cache($test, _blue_cache());

  _enter_vr($info, 'blue');
  my $subnets = $info->vrf_subnets('blue');
  cmp_deeply($subnets->{'10.200.0.0/24'},
    superhashof({ifindex => 1000014, sources => ['route']}),
    'blue\'s 10.200.0.0/24 is read from its connected route');
  cmp_deeply($subnets->{'10.202.0.0/24'}{sources}, ['address', 'route'],
    'A subnet in both the address table and the routes lists both');
  ok(!exists $subnets->{'10.201.0.0/24'}, 'red\'s subnet is not blue\'s');
  ok(!exists $subnets->{'10.200.0.1/32'}, 'A host route is not a subnet');
}

sub _v6 {
  return join ':', unpack '(H4)*', pack 'C*', (_arcs(shift))[2 .. 17];
}

sub _address_list {
  my $rows = shift;
  return [sort map { "$_->{ifindex} $_->{ip}" } values %$rows];
}

sub i_vrf__default_context__router_interface_and_its_vlan : Tests(2) {
  my $test = shift;
  my $info = _use_cache($test, _default_cache());

  cmp_deeply(scalar $info->i_vrf(),
    {1000022 => 'default', 1000023 => 'default'},
    'The route\'s router interface and the VLAN interface named for it');
  is($info->{_vrf_walked}{default}{i_name}, 1,
    'The ifName walk counts toward the read');
}

sub vrf_addresses__default_context__address_on_vlan_interface : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _default_cache());

  cmp_deeply(_address_list($info->vrf_addresses('default')),
    ['1000022 203.0.113.21'],
    'The address on the VLAN interface whose router interface has the route');
}

sub vrf_neighbors__default_context__reds_row_dropped : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _default_cache());

  cmp_deeply($info->vrf_neighbors('default'), {},
    'red\'s neighbor the default context serves on red\'s port is dropped');
}

sub vrf_neighbors__grey_context__reds_row_dropped : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _grey_cache());

  _enter_vr($info, 'grey');
  cmp_deeply($info->vrf_neighbors('grey'), {},
    'red\'s neighbor the grey context serves on red\'s port is dropped');
}

sub vrf_addresses__red_context__ipv4_only_vlan_kept : Tests(2) {
  my $test = shift;
  my $info = _use_cache($test, _exos_vrf_cache(_exos_address_store(),
    _exos_route_store(grep { $_->[3] != 1000015 } @RED_ROUTES)));

  _enter_vr($info, 'red');
  is($info->i_vrf()->{1000015}, 'red',
    'A VLAN with only IPv4 routes is a member through its router interface');
  ok(exists $info->vrf_addresses('red')->{'1000015.10.201.0.1'},
    '... and its IPv4 address is red\'s');
}

sub vrf_addresses__red_context__ipv6_anycast_listed : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _red_cache());

  _enter_vr($info, 'red');
  cmp_deeply(_address_list($info->vrf_addresses('red')),
    [sort '1000011 10.200.0.1', '1000015 10.201.0.1',
      '1000011 ' . _v6('2001:db8:0:0:0:0:0:1'),
      '1000015 ' . _v6('2001:db8:1:0:0:0:0:1'),
      '1000011 ' . _v6($EXOS_LINK_LOCAL)],
    'IPv4 addresses and the IPv6 ones EXOS types anycast(2)');
}

sub vrf_addresses__grey_context__host_addresses : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _grey_cache());

  _enter_vr($info, 'grey');
  cmp_deeply(_address_list($info->vrf_addresses('grey')),
    ['1000020 10.204.0.1', '1000020 ' . _v6('2001:db8:4:0:0:0:0:1')],
    'grey\'s IPv4 and IPv6 host addresses, on the VLAN interface');
}

# Rows EXOS does not serve, to show which rule drops what: one at the
# chassis MAC on a router interface, and the device link-local, which is
# its own only on the port that holds it
sub vrf_neighbors__red_context__own_rows_dropped : Tests(3) {
  my $test  = shift;
  my $cache = _red_cache();
  my $macs  = $cache->{store}{ip_n2p_phys_addr};
  my $local = join '.', _arcs($EXOS_LINK_LOCAL);
  $macs->{'1000012.1.4.10.200.0.9'} = $EXOS_MAC;
  $macs->{"1000011.$local"} = pack('C6', 2, 0, 0, 0, 2, 9);
  $macs->{"1000015.$local"} = pack('C6', 2, 0, 0, 0, 2, 9);
  my $info = _use_cache($test, $cache);

  _enter_vr($info, 'red');
  my $rows = _address_list($info->vrf_neighbors('red'));
  ok(!(grep { $_ eq '1000012 10.200.0.9' } @$rows),
    'A row at the router interface\'s MAC is the device\'s own');
  ok(!(grep { $_ eq '1000011 ' . _v6($EXOS_LINK_LOCAL) } @$rows),
    'The link-local on the port holding it is the device\'s own');
  ok((grep { $_ eq '1000015 ' . _v6($EXOS_LINK_LOCAL) } @$rows),
    '... on another port it is a neighbor');
}



sub snmp_context__xos__unchanged : Tests(1) {
  my $test = shift;
  my $info = $test->{info};

  cmp_deeply($info->snmp_context('vrf', 'red'),
    {kind => 'vrf', id => 'red', v2c => undef, v3 => 'red'},
    'ExtremeXOS stays SNMPv3 only');
}

sub vrf_context_hooks__xos_and_extremeware__unchanged : Tests(4) {
  my $test = shift;
  my $info = _use_cache($test, _default_cache());

  $info->{_description} = 'Summit48si - Version 7.8.4b4';
  is($info->_vrf_context_filters(), 0, 'ExtremeWare: no context mode');
  cmp_deeply($info->_vrf_vendor_instances(), {}, 'ExtremeWare: no list');
  $info->{_description}
    = 'ExtremeXOS (Stack) version 33.6.1.7 by release-manager';
  cmp_deeply($info->_vrf_vendor_instances(), {}, 'EXOS: no list');
  cmp_deeply($info->_vrf_vendor_membership(), {}, 'EXOS: no membership');
}

sub _enter_community {
  my ($info, $community) = @_;
  $info->{args}{Community}      = 'public';
  $info->session()->{Version}   = 2;
  $info->session()->{Community} = $community;
  return;
}

sub _vrf_community_context__xos__undef : Tests(1) {
  my $test = shift;
  my $info = _use_cache($test, _red_cache());

  _enter_community($info, 'public-red');
  is($info->_vrf_community_context(), undef,
    'ExtremeXOS answers no v2c session');
}

sub _prime_lag {
    my ( $test, %store ) = @_;

    $test->{info}->clear_cache();
    $test->{info}->cache(
        {   ( map { ( '_' . $_ ) => 1 } keys %store ),
            store => \%store,
        }
    );
    return;
}

sub _prime_exos_mlag {
    my $test = shift;

    $test->_prime_lag(
        ex_loadshare          => { '1001.1001' => 'active', '1001.1002' => 'active' },
        ex_mlag_port_id       => { 1001 => 10 },
        ex_mlag_port_peer     => { 1001 => 'peer1' },
        ex_mlag_port_state    => { 1001 => 'active' },
        ex_mlag_peer_ip       => { 'peer1' => pack( 'C4', 10, 0, 0, 2 ) },
        ex_mlag_peer_status   => { 'peer1' => 'up' },
        ex_mlag_peer_lacp_mac => { 'peer1' => pack( 'H*', '000496000001' ) },
    );
    return;
}

sub agg_ports : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'agg_ports' );
    $test->_prime_exos_mlag();
    cmp_deeply( $test->{info}->agg_ports(),
        { 1001 => 1001, 1002 => 1001 },
        q(Every loadshare port maps to the master, the master included) );
}

sub agg_ports__one_port_group__maps_to_itself : Tests(1) {
    my $test = shift;

    $test->_prime_lag( ex_loadshare => { '1005.1005' => 'active' } );
    cmp_deeply( $test->{info}->agg_ports(),
        { 1005 => 1005 }, q(The only port of a group is its own member) );
}

sub agg_ports__no_loadshare_rows__returns_empty : Tests(1) {
    my $test = shift;

    $test->_prime_lag( ex_loadshare => {} );
    cmp_deeply( $test->{info}->agg_ports(),
        {}, q(No loadshare rows gives an empty hash) );
}

sub lag_groups__exos_mlag_port__adds_mc : Tests(5) {
    my $test = shift;

    $test->_prime_exos_mlag();
    my $record = $test->{info}->lag_groups()->{1001};
    cmp_deeply( [ sort keys %{ $record->{members} } ],
        [ 1001, 1002 ], q(Master and member are members of the aggregate) );
    cmp_deeply(
        $record->{mc},
        {   kind   => 'mlag',
            group  => 10,
            domain => 'peer1',
            state  => 'active',
        },
        q(MLAG port gives mc)
    );
    is( $record->{sources}{mc},
        'EXTREME-MLAG-MIB::extremeMlagPortId', q(... and names its source) );
    is( $record->{sources}{members},
        'agg_ports', q(Members still come from agg_ports) );
    is( $record->{lacp}, 0, q(No IEEE row: lacp 0) );
}

sub lag_groups__mlag_port_is_member__mc_on_aggregate : Tests(1) {
    my $test = shift;

    $test->_prime_exos_mlag();
    $test->{info}{store}{ex_mlag_port_id} = { 1002 => 10 };
    $test->{info}{store}{ex_mlag_port_peer} = { 1002 => 'peer1' };
    $test->{info}{store}{ex_mlag_port_state} = { 1002 => 'active' };
    is( $test->{info}->lag_groups()->{1001}{mc}{group},
        10, q(MLAG port that is a member marks its aggregate) );
}

sub mlag_domains__peer_ip_served_as_text__text_accepted : Tests(3) {
    my $test = shift;

    $test->_prime_exos_mlag();
    foreach my $text ( '192.0.2.2', '2001:db8::2' ) {
        $test->{info}{store}{ex_mlag_peer_ip} = { 'peer1' => $text };
        is( $test->{info}->mlag_domains()->{peer1}{peer},
            $text, qq(Text address $text is reported) );
    }
    $test->{info}{store}{ex_mlag_peer_ip} = { 'peer1' => 'not an address' };
    is( $test->{info}->mlag_domains()->{peer1}{peer},
        undef, q(Text that is no address is not reported) );
}

sub private_ex_text_address : Tests(5) {
    my $test = shift;
    my $read = \&SNMP::Info::Layer3::Extreme::_ex_text_address;

    is( $read->('::1'), '::1', q(ex_text_address__loopback__is_read) );
    is( $read->('::ffff:192.0.2.1'),
        '::ffff:192.0.2.1', q(ex_text_address__mapped_ipv4__is_read) );
    is( $read->('a:b'), undef, q(ex_text_address__one_colon__is_undef) );
    is( $read->( ':' x 46 ),
        undef, q(ex_text_address__over_45_characters__is_undef) );
    ok( $test->finishes_within( 3, sub { $read->( ':' x 7000 . 'x' ) } ),
        q(ex_text_address__long_text__finishes) );
}

sub lag_groups__mlag_port_alone__gets_own_record : Tests(9) {
    my $test = shift;

    $test->_prime_exos_mlag();
    my $store = $test->{info}{store};
    $store->{ex_loadshare}{'1005.1005'} = 'active';
    $store->{ex_mlag_port_id}{$_}      = 20 for 1005, 1010;
    $store->{ex_mlag_port_peer}{$_}    = 'peer1' for 1005, 1010;
    $store->{ex_mlag_port_state}{$_}   = 'active' for 1005, 1010;
    my $groups = $test->{info}->lag_groups();

    foreach my $port ( 1005, 1010 ) {
        cmp_deeply( [ keys %{ $groups->{$port}{members} } ],
            [$port], qq(Port $port is the member of its own record) );
        is( $groups->{$port}{mc}{group}, 20, q(... which keeps mc) );
    }
    is( $groups->{1005}{sources}{members},
        'agg_ports', q(A load sharing group's member comes from agg_ports) );
    is( $groups->{1010}{sources}{members},
        'EXTREME-MLAG-MIB::extremeMlagPortLocalPortIfIndex',
        q(A port with no load sharing row comes from the MLAG table) );
    is( $groups->{1010}{lacp}, 0, q(No IEEE identity: lacp 0) );
    is( $groups->{1001}{mc}{group}, 10, q(Other records unchanged) );
    ok( !exists $groups->{1002},
        q(A load sharing member does not get a record) );
}

sub lag_groups__one_port_group_no_mlag__gets_record : Tests(1) {
    my $test = shift;

    $test->_prime_lag( ex_loadshare => { '1005.1005' => 'active' } );
    my $groups = $test->{info}->lag_groups();
    cmp_deeply( [ keys %{ $groups->{1005}{members} } ],
        [1005], q(A one-port group is an aggregate without MLAG) );
}

sub lag_groups__lone_master_without_attached_row__members_has_source
    : Tests(2) {
    my $test = shift;

    $test->_prime_lag(
        lag_actor_system => { 1005 => pack( 'H*', '001122334455' ) },
        ex_loadshare     => { '1005.1005' => 'active' },
    );
    my $record = $test->{info}->lag_groups()->{1005};
    cmp_deeply( [ keys %{ $record->{members} } ],
        [1005], q(Lone master is its own member) );
    is( $record->{sources}{members},
        'agg_ports', q(... and agg_ports names the member) );
}

sub lag_groups_complete__vendor_walk_incomplete__returns_0 : Tests(2) {
    my $test = shift;

    $test->_prime_exos_mlag();
    is( $test->{info}->lag_groups_complete(), 1, q(Complete walks give 1) );
    $test->{info}{walk_status}{ex_mlag_port_state} = { complete => 0 };
    is( $test->{info}->lag_groups_complete(),
        0, q(Incomplete EXOS MLAG walk gives 0) );
}

sub mlag_domains : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'mlag_domains' );
    $test->_prime_exos_mlag();
    cmp_deeply(
        $test->{info}->mlag_domains(),
        {   peer1 => {
                kind       => 'mlag',
                system_mac => '00:04:96:00:00:01',
                peer       => '10.0.0.2',
                status     => 'up',
                sources    => {
                    system_mac => 'EXTREME-MLAG-MIB::extremeMlagPeerOperLacpMac',
                    peer       => 'EXTREME-MLAG-MIB::extremeMlagPeerIP',
                    status =>
                        'EXTREME-MLAG-MIB::extremeMlagPeerCheckPointStatus',
                },
            }
        },
        q(Peer table gives an mlag domain keyed by peer name)
    );
}

sub mlag_domains__string_index__decodes_peer_name : Tests(1) {
    my $test = shift;

    $test->_prime_lag(
        ex_mlag_peer_ip => { '5.112.101.101.114.49' => pack( 'C4', 10, 0, 0, 2 ) } );
    cmp_deeply( [ keys %{ $test->{info}->mlag_domains() } ],
        ['peer1'], q(Length-prefixed string index decodes to the name) );
}

# An EXOS access switch: extremeFdbMacExosFdbTable is keyed by MAC and VLAN
# ifIndex, BRIDGE-MIB has one row per MAC, Q-BRIDGE has none. The gateway MAC
# is in three VLANs, on port 1002 in one of them; BRIDGE-MIB lists one port.
sub _exos_fdb_store {
    my $host    = '2.0.0.0.0.17';
    my $gateway = '2.0.0.0.0.1';

    return (
        ex_exos_fw_port => {
            "$host.1000008"    => 1003,
            "$gateway.1000007" => 1001,
            "$gateway.1000008" => 1001,
            "$gateway.1000009" => 1002,
        },
        ex_exos_fw_status => {
            "$host.1000008"    => 'learned',
            "$gateway.1000007" => 'learned',
            "$gateway.1000008" => 'learned',
            "$gateway.1000009" => 'mgmt',
        },
        ex_vlan_id =>
            { 1000004 => 1, 1000007 => 11, 1000008 => 21, 1000009 => 91 },
        bp_index  => { 1 => 1001, 2 => 1002, 3 => 1003 },
        fw_mac    => {
            $host    => pack( 'C6', 2, 0, 0, 0, 0, 17 ),
            $gateway => pack( 'C6', 2, 0, 0, 0, 0, 1 ),
        },
        fw_port      => { $host => 3,         $gateway => 1 },
        fw_status    => { $host => 'learned', $gateway => 'learned' },
        qb_fw_port   => {},
        qb_fw_status => {},
        qb_fdb_index => {},
        ex_fw_mac    => {},
        ex_fw_port   => {},
        ex_fw_status => {},
    );
}

# BRIDGE-MIB answers, as before the vendor table was read.
sub _fdb_from_bridge_mib_ok {
    my ( $test, $name ) = @_;

    my $info = $test->{info};
    cmp_deeply(
        [ map { $info->$_() } qw/fw_mac fw_port fw_status qb_fw_vlan/ ],
        [   {   '2.0.0.0.0.17' => '02:00:00:00:00:11',
                '2.0.0.0.0.1'  => '02:00:00:00:00:01',
            },
            { '2.0.0.0.0.17' => 3,         '2.0.0.0.0.1' => 1 },
            { '2.0.0.0.0.17' => 'learned', '2.0.0.0.0.1' => 'learned' },
            {},
        ],
        $name
    );
    return;
}

sub fw_mac : Tests(3) {
    my $test = shift;

    can_ok( $test->{info}, 'fw_mac' );

    $test->_prime_stp( _exos_fdb_store() );
    cmp_deeply(
        $test->{info}->fw_mac(),
        {   '2.0.0.0.0.17.1000008' => '02:00:00:00:00:11',
            '2.0.0.0.0.1.1000007'  => '02:00:00:00:00:01',
            '2.0.0.0.0.1.1000008'  => '02:00:00:00:00:01',
            '2.0.0.0.0.1.1000009'  => '02:00:00:00:00:01',
        },
        q(EXOS lists a MAC once per VLAN)
    );

    $test->{info}->clear_cache();
    is( $test->{info}->fw_mac(), undef, q(No data returns undef) );
}

sub fw_port : Tests(3) {
    my $test = shift;

    can_ok( $test->{info}, 'fw_port' );

    $test->_prime_stp( _exos_fdb_store() );
    cmp_deeply(
        $test->{info}->fw_port(),
        {   '2.0.0.0.0.17.1000008' => 3,
            '2.0.0.0.0.1.1000007'  => 1,
            '2.0.0.0.0.1.1000008'  => 1,
            '2.0.0.0.0.1.1000009'  => 2,
        },
        q(EXOS port ifIndexes are returned as bridge ports, per VLAN)
    );

    $test->{info}->clear_cache();
    is( $test->{info}->fw_port(), undef, q(No data returns undef) );
}

sub fw_status : Tests(3) {
    my $test = shift;

    can_ok( $test->{info}, 'fw_status' );

    $test->_prime_stp( _exos_fdb_store() );
    cmp_deeply(
        $test->{info}->fw_status(),
        {   '2.0.0.0.0.17.1000008' => 'learned',
            '2.0.0.0.0.1.1000007'  => 'learned',
            '2.0.0.0.0.1.1000008'  => 'learned',
            '2.0.0.0.0.1.1000009'  => 'mgmt',
        },
        q(EXOS status is keyed like fw_mac)
    );

    $test->{info}->clear_cache();
    is( $test->{info}->fw_status(), undef, q(No data returns undef) );
}

sub qb_fw_vlan : Tests(4) {
    my $test = shift;

    can_ok( $test->{info}, 'qb_fw_vlan' );

    my %store = _exos_fdb_store();
    $test->_prime_stp(%store);
    cmp_deeply(
        $test->{info}->qb_fw_vlan(),
        {   '2.0.0.0.0.17.1000008' => 21,
            '2.0.0.0.0.1.1000007'  => 11,
            '2.0.0.0.0.1.1000008'  => 21,
            '2.0.0.0.0.1.1000009'  => 91,
        },
        q(EXOS VLAN ifIndexes are returned as VLAN IDs)
    );

    delete $store{ex_vlan_id}{1000009};
    $test->_prime_stp(%store);
    cmp_deeply(
        [   $test->{info}->qb_fw_vlan()->{'2.0.0.0.0.1.1000009'},
            $test->{info}->fw_port()->{'2.0.0.0.0.1.1000009'}
        ],
        [ undef, 2 ],
        q(An entry whose VLAN has no ID keeps its port and gets no VLAN)
    );

    $test->{info}->clear_cache();
    cmp_deeply( $test->{info}->qb_fw_vlan(), {},
        q(No data returns empty hash) );
}

sub fw_methods__qbridge_serves_rows__qbridge_used : Tests(1) {
    my $test = shift;

    $test->_prime_stp(
        _exos_fdb_store(),
        qb_fw_port   => { '21.2.0.0.0.0.17' => 3 },
        qb_fw_status => { '21.2.0.0.0.0.17' => 'learned' },
    );
    my $info = $test->{info};
    cmp_deeply(
        [ map { $info->$_() } qw/fw_mac fw_port fw_status qb_fw_vlan/ ],
        [   { '21.2.0.0.0.0.17' => '02:00:00:00:00:11' },
            { '21.2.0.0.0.0.17' => 3 },
            { '21.2.0.0.0.0.17' => 'learned' },
            { '21.2.0.0.0.0.17' => 21 },
        ],
        q(Q-BRIDGE rows are preferred to the vendor table)
    );
}

sub fw_methods__no_exos_table__bridge_mib_used : Tests(1) {
    my $test = shift;

    $test->_prime_stp( _exos_fdb_store(), ex_exos_fw_port => {} );
    $test->_fdb_from_bridge_mib_ok(
        q(Without the vendor table BRIDGE-MIB is used));
}

sub fw_methods__exos_ports_unmapped__bridge_mib_used : Tests(1) {
    my $test = shift;

    $test->_prime_stp( _exos_fdb_store(),
        ex_exos_fw_port => { '2.0.0.0.0.17.1000008' => 3 } );
    $test->_fdb_from_bridge_mib_ok(
        q(A vendor table with no known port ifIndex is not used));
}

sub fw_methods__exos_port_0__entry_dropped : Tests(4) {
    my $test = shift;

    my %store = _exos_fdb_store();
    $store{ex_exos_fw_port}{'2.0.0.0.0.17.1000008'} = 0;
    $test->_prime_stp(%store);
    foreach my $method (qw/fw_mac fw_port fw_status qb_fw_vlan/) {
        cmp_deeply(
            [ sort keys %{ $test->{info}->$method() } ],
            [   '2.0.0.0.0.1.1000007', '2.0.0.0.0.1.1000008',
                '2.0.0.0.0.1.1000009'
            ],
            qq($method drops an entry with no learned port)
        );
    }
}

sub fw_methods__no_bridge_port_map__ifindex_kept : Tests(1) {
    my $test = shift;

    $test->_prime_stp(
        _exos_fdb_store(),
        bp_index => {},
        i_index  => { 1001 => 1001, 1002 => 1002, 1003 => 1003 },
    );
    is( $test->{info}->fw_port()->{'2.0.0.0.0.17.1000008'},
        1003, q(Ports match the ifIndex map bp_index falls back to) );
}

# ExtremeWare's older table, used when nothing else has rows.
sub fw_methods__only_older_vendor_table__still_used : Tests(1) {
    my $test = shift;

    $test->_prime_stp(
        _exos_fdb_store(),
        ex_exos_fw_port => {},
        fw_mac          => {},
        fw_port         => {},
        fw_status       => {},
        ex_fw_mac       => { '17.1' => pack( 'C6', 2, 0, 0, 0, 0, 17 ) },
        ex_fw_port      => { '17.1' => 1003 },
        ex_fw_status    => { '17.1' => 'learned' },
    );
    my $info = $test->{info};
    cmp_deeply(
        [ map { $info->$_() } qw/fw_mac fw_port fw_status qb_fw_vlan/ ],
        [   { '17.1' => '02:00:00:00:00:11' }, { '17.1' => 1003 },
            { '17.1' => 'learned' },           {},
        ],
        q(extremeFdbMacFdbTable remains the last fallback)
    );
}

1;
