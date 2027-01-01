# Test::SNMP::Info::RapidCity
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

package Test::SNMP::Info::RapidCity;

use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::RapidCity;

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

sub _lag_vendor_domains__ist_served_only__no_domain : Tests(1) {
  my $test = shift;

  $test->{info}->cache({
    _rc_ist_status => 'up', _rc_ist_peer => '10.1.1.2', _rc_ist_vlan => 100,
  });
  cmp_deeply($test->{info}->_lag_vendor_domains(), {},
    'The IST is not read without the legacy mixin');
}

sub _lag_vendor_domains__vist_served__reports_vist : Tests(1) {
  my $test = shift;

  $test->{info}->cache({
    _rc_vist_status => 'up', _rc_vist_peer => '10.255.0.2',
    _rc_vist_vlan   => 4000,
  });
  cmp_deeply([keys %{$test->{info}->_lag_vendor_domains()}], ['vist'],
    'The virtual IST is reported');
}

sub i_duplex__cpu_rows_cached__ignores_them : Tests(1) {
  my $test = shift;

  $test->{info}->cache({
    _rc_duplex => 1, _rc_cpu_duplex => 1,
    store => {rc_duplex => {65 => 'full'}, rc_cpu_duplex => {1 => 'half'}},
  });
  cmp_deeply($test->{info}->i_duplex(), {65 => 'full'},
    'Only the rcPortTable rows are reported');
}

sub i_bpduguard_enabled__guard_column_served__reports_it : Tests(1) {
  my $test = shift;

  $test->{info}->cache({
    _rc_i_bpduguard  => 1, _rc_i_bpdufilter => 1,
    store => {
      rc_i_bpduguard  => {1 => 'true',  2 => 'false'},
      rc_i_bpdufilter => {1 => 'false', 2 => 'false'},
    },
  });
  cmp_deeply($test->{info}->i_bpduguard_enabled(),
    {1 => 'true', 2 => 'false'},
    'rcPortBpduGuardAdminEnabled is preferred');
}

sub i_bpduguard_enabled__only_filtering_served__falls_back : Tests(1) {
  my $test = shift;

  $test->{info}->cache({
    _rc_i_bpdufilter => 1,
    store => {rc_i_bpdufilter => {64 => 'false', 65 => 'true'}},
  });
  cmp_deeply($test->{info}->i_bpduguard_enabled(),
    {64 => 'false', 65 => 'true'},
    'The obsolete rcPortBpduFilteringOperEnabled is the fallback');
}

sub i_bpduguard_enabled__neither_served__returns_undef : Tests(1) {
  my $test = shift;

  is($test->{info}->i_bpduguard_enabled(), undef,
    'No data without either column');
}

sub _lag_vendor_domains__peer_unset__no_domain : Tests(1) {
  my $test = shift;

  $test->{info}->cache({
    _rc_vist_status => 'down', _rc_vist_peer => '0.0.0.0',
    _rc_vist_vlan   => 0,
  });
  cmp_deeply($test->{info}->_lag_vendor_domains(), {},
    'An unset peer address is not a domain');
}

# rcMltPortMembers sets one bit per member ifIndex
sub _prime_mlt_members {
  my ($test, %members_of) = @_;

  my %ports;
  foreach my $id (keys %members_of) {
    my %member = map { $_ => 1 } @{$members_of{$id}};
    $ports{$id} = pack('B*', join('', map { $member{$_} ? 1 : 0 } 0 .. 199));
  }
  $test->{info}->cache({
    _rc_mlt_ports => 1, _rc_mlt_index => 1,
    store => {
      rc_mlt_ports => \%ports,
      rc_mlt_index => {map { $_ => 6143 + $_ } keys %members_of},
    },
  });
  return;
}

sub agg_ports : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'agg_ports');
  $test->_prime_mlt_members(1 => [192, 193], 2 => [194]);
  cmp_deeply($test->{info}->agg_ports(),
    {192 => 6144, 193 => 6144, 194 => 6145}, 'Members map to the MLT');
}

# Each read builds new hashes, so an answer that follows hash order varies
sub agg_ports__port_in_two_mlts__lowest_mlt_wins : Tests(1) {
  my $test = shift;

  my %answers;
  foreach my $read (1 .. 20) {
    $test->_prime_mlt_members(map { $_ => [192] } 1 .. 8);
    $answers{ $test->{info}->agg_ports()->{192} } = 1;
    $test->{info}->clear_cache();
  }
  cmp_deeply([keys %answers], [6144], 'MLT 1 on every read');
}

# rcMltDesignatedPort reads 536870912 once every member is down
sub agg_ports__designated_port_not_a_member__keys_by_mlt_ifindex : Tests(1) {
  my $test = shift;

  $test->_prime_mlt_members(1 => [192, 193]);
  $test->{info}->cache({
    _rc_mlt_dp => 1,
    store => {%{$test->{info}->{store}}, rc_mlt_dp => {1 => 536870912}},
  });
  cmp_deeply($test->{info}->agg_ports(), {192 => 6144, 193 => 6144},
    'Members map to rcMltIfIndex');
}

sub agg_ports__designated_port_a_member__keys_by_it : Tests(1) {
  my $test = shift;

  $test->_prime_mlt_members(1 => [192, 193]);
  $test->{info}->cache({
    _rc_mlt_dp => 1,
    store => {%{$test->{info}->{store}}, rc_mlt_dp => {1 => 193}},
  });
  cmp_deeply($test->{info}->agg_ports(), {192 => 193, 193 => 193},
    'Members map to the designated port');
}

sub _port_list {
  my %member = map { $_ => 1 } @_;
  return pack('B*', join('', map { $member{$_} ? 1 : 0 } 0 .. 199));
}

# Port shapes from an ERS 4950 walk: rcVlanPortType is access on every
# port, whatever rcVlanPortPerformTagging says.
sub _prime_port_vlans {
  my ($test, $ports) = @_;

  my (%type, %tagging, %untag_def, %pvid, %members);
  foreach my $port (keys %$ports) {
    my $row = $ports->{$port};
    $type{$port}      = $row->{type};
    $tagging{$port}   = $row->{tagging}   if defined $row->{tagging};
    $untag_def{$port} = $row->{untag_def} if defined $row->{untag_def};
    $pvid{$port}      = $row->{pvid};
    push @{$members{$_}}, $port foreach @{$row->{vlans}};
  }
  $test->{info}->cache({
    _rcVlanPortType => 1, _rcVlanPortPerformTagging => 1,
    _rcVlanPortUntagDefaultVlan => 1, _rc_i_vlan_pvid => 1,
    _rc_vlan_members => 1,
    store => {
      rcVlanPortType              => \%type,
      rcVlanPortPerformTagging    => \%tagging,
      rcVlanPortUntagDefaultVlan  => \%untag_def,
      rc_i_vlan_pvid              => \%pvid,
      rc_vlan_members =>
        {map { $_ => _port_list(@{$members{$_}}) } keys %members},
    },
  });
  return;
}

sub i_vlan_membership_untagged : Tests(8) {
  my $test = shift;

  can_ok($test->{info}, 'i_vlan_membership_untagged');
  $test->_prime_port_vlans({
    1 => {type => 'access', tagging => 'untagPvidOnly', pvid => 315,
          vlans => [315, 331]},
    2 => {type => 'access', tagging => 'false', pvid => 315,
          vlans => [315]},
    3 => {type => 'access', pvid => 315, vlans => [315]},
    4 => {type => 'trunk', tagging => 'tagPvidOnly', pvid => 319,
          vlans => [315, 319, 331]},
    5 => {type => 'trunk', tagging => 'true', untag_def => 'true',
          pvid => 319, vlans => [315, 319]},
    50 => {type => 'access', tagging => 'true', pvid => 319,
           vlans => [315, 319, 331]},
    6 => {type => 'access', tagging => 'untagPvidOnly', pvid => 319,
          vlans => [315, 331]},
  });
  my $untagged = $test->{info}->i_vlan_membership_untagged();

  cmp_deeply($untagged->{1}, [315],
    'i_vlan_membership_untagged__untag_pvid_only__returns_pvid_alone');
  cmp_deeply($untagged->{2}, [315],
    'i_vlan_membership_untagged__tagging_false__returns_all_vlans');
  cmp_deeply($untagged->{3}, [315],
    'i_vlan_membership_untagged__no_tagging_access__returns_all_vlans');
  cmp_deeply($untagged->{4}, bag(315, 331),
    'i_vlan_membership_untagged__tag_pvid_only__returns_all_but_pvid');
  cmp_deeply($untagged->{5}, [319],
    'i_vlan_membership_untagged__untag_default_vlan__returns_pvid');
  ok(!exists $untagged->{50},
    'i_vlan_membership_untagged__tagging_true_on_access_type__returns_none');
  ok(!exists $untagged->{6},
    'i_vlan_membership_untagged__pvid_not_a_member__returns_none');
}

sub i_vlan_membership : Tests(2) {
  my $test = shift;
  my $info = $test->{info};

  $info->{_rc_vlan_members} = 1;
  $info->{store}{rc_vlan_members} = {
    10 => _port_list(3, 4), 20 => _port_list(3), 30 => "\xFF" x 4097,
  };
  my $members = $info->i_vlan_membership();
  cmp_bag($members->{3}, [10, 20], 'i_vlan_membership__port_in_two_vlans');
  cmp_deeply([sort keys %{$members}],
    [3, 4], 'i_vlan_membership__oversized_list__is_not_read');
}

sub _prime_setter_session {
  my ($test, $auto) = @_;

  my $sess = $test->{info}{sess};
  $sess->{Data} = {'RAPID-CITY::rcPortAutoNegotiate' => {5 => $auto}};
  $sess->{_sets} = [];
  $sess->mock('set', sub {
    my ($self, $oid, $value) = @_;
    my $iid;
    ($oid, $iid) = $oid =~ /^(.+)\.(\d+)$/;
    my $name = $oid =~ /^[.]?\d/ ? SNMP::translateObj($oid) : $oid;
    $name =~ s/^.*:://;
    push @{$self->{_sets}}, "$name.$iid=$value";
    return 1;
  });
  return $sess;
}

sub private_check_forbidden_ports : Tests(4) {
  my $test = shift;
  my $info = $test->{info};

  $test->mock_session->{Data}{'RAPID-CITY::rcVlanNotAllowToJoin'}
    = {10 => _port_list(3, 12)};

  ok(!$info->_check_forbidden_ports(10, 3),
    'check_forbidden_ports__listed_port__is_refused');
  like($info->error(), qr/IfIndex: 3 in forbidden list for VLAN: 10/,
    '... and the error names the port and VLAN');
  ok($info->_check_forbidden_ports(10, 4),
    'check_forbidden_ports__other_port__is_allowed');
  ok($info->_check_forbidden_ports(20, 3),
    'check_forbidden_ports__vlan_without_a_list__is_allowed');
}

sub _capture_sets {
  my $test = shift;

  my @sets;
  $test->{info}{sess}->mock('set', sub {
    my ($session, $oid, $value) = @_;
    if (ref $oid) {
      push @sets, map { [@{$_}[0 .. 2]] } @{$oid};
      return 1;
    }
    my ($leaf, $iid) = split /[.]/, SNMP::translateObj($oid), 2;
    push @sets, [$leaf, $iid, $value];
    return 1;
  });
  return \@sets;
}

sub _serve_vlans {
  my ($test, $members) = @_;

  $test->{info}{sess}{Data} = {
    'IF-MIB::ifIndex'                       => {3 => 3, 4 => 4},
    'RAPID-CITY::rcVlanId'                  => {10 => 10, 20 => 20},
    'RAPID-CITY::rcVlanPortMembers'         => $members,
    'RAPID-CITY::rcVlanNotAllowToJoin'
      => {10 => _port_list(), 20 => _port_list()},
    'RAPID-CITY::rcVlanPortDefaultVlanId'   => {3 => 10, 4 => 10},
    'RAPID-CITY::rcVlanPortPerformTagging'  => {3 => 2, 4 => 2},
  };
  return $test->_capture_sets();
}

sub vlan_setters__member_list : Tests(11) {
  my $test = shift;
  my $info = $test->{info};
  no warnings 'redefine';
  local *SNMP::Info::RapidCity::_validate_vlan_param = sub { return 1 };
  local *SNMP::Info::RapidCity::_rc_i_vlan_tagging
    = sub { return {3 => 'untagAll'} };

  my $sets = $test->_serve_vlans({10 => _port_list(3, 4), 20 => _port_list()});
  ok($info->set_i_vlan(20, 3), 'set_i_vlan__both_lists_served__succeeds');
  cmp_deeply([@{$sets}[0, 1]],
    [[ignore(), 20, _port_list(3)], [ignore(), 10, _port_list(4)]],
    'set_i_vlan__both_lists_served__moves_only_the_port');

  my %missing = (10 => {20 => _port_list()}, 20 => {10 => _port_list(3, 4)});
  foreach my $vlan (sort keys %missing) {
    $sets = $test->_serve_vlans($missing{$vlan});
    ok(!$info->set_i_vlan(20, 3), "set_i_vlan__no_list_for_${vlan}__fails");
    cmp_deeply($sets, [], "set_i_vlan__no_list_for_${vlan}__sets_nothing");
    like($info->error() // '', qr/member ports of VLAN $vlan/,
      '... and names the VLAN');
  }

  $sets = $test->_serve_vlans({10 => _port_list(3, 4)});
  foreach my $method (qw(set_add_i_vlan_tagged set_remove_i_vlan_tagged)) {
    $info->$method(20, 3);
    like($info->error() // '', qr/member ports of VLAN 20/,
      "${method}__no_member_list__reports_why");
  }
  $sets = $test->_serve_vlans({10 => '', 20 => _port_list()});
  ok($info->set_i_vlan(20, 3), 'set_i_vlan__empty_list_served__succeeds');
}

sub tagged_vlan_setters : Tests(6) {
  my $test = shift;
  my $info = $test->{info};
  no warnings 'redefine';
  local *SNMP::Info::RapidCity::_validate_vlan_param = sub { return 1 };

  can_ok($info, 'set_add_i_vlan_tagged', 'set_remove_i_vlan_tagged');
  my $lists = {10 => _port_list(3, 4), 20 => _port_list(5)};

  my $sets = $test->_serve_vlans($lists);
  ok($info->set_add_i_vlan_tagged(20, 3), 'set_add_i_vlan_tagged__succeeds');
  cmp_deeply($sets, [['rcVlanPortMembers', 20, _port_list(3, 5)]],
    'set_add_i_vlan_tagged__adds_the_port_to_the_list_it_read');

  $sets = $test->_serve_vlans($lists);
  ok($info->set_remove_i_vlan_tagged(10, 3),
    'set_remove_i_vlan_tagged__succeeds');
  cmp_deeply($sets, [['rcVlanPortMembers', 10, _port_list(4)]],
    'set_remove_i_vlan_tagged__removes_the_port_from_the_list_it_read');
  is($info->error(), undef, '... and no error is reported');
}

sub set_i_speed_admin : Tests(7) {
  my $test = shift;

  can_ok($test->{info}, 'set_i_speed_admin');
  my $sess = $test->_prime_setter_session('false');
  ok($test->{info}->set_i_speed_admin(10000, 5), 'set_i_speed_admin__10000__true');
  cmp_deeply($sess->{_sets}, ['rcPortAdminSpeed.5=4'],
    'set_i_speed_admin__10000__sets_mbps10000');

  $sess = $test->_prime_setter_session('false');
  $test->{info}->set_i_speed_admin(25000, 5);
  cmp_deeply($sess->{_sets}, ['rcPortAdminSpeed.5=7'],
    'set_i_speed_admin__25000__sets_mbps25000');

  $sess = $test->_prime_setter_session('false');
  ok(!$test->{info}->set_i_speed_admin(2500, 5),
    'set_i_speed_admin__2500__refuses');
  cmp_deeply($sess->{_sets}, [], 'set_i_speed_admin__2500__sets_nothing');

  $sess = $test->_prime_setter_session('true');
  $test->{info}->set_i_speed_admin('auto', 5);
  cmp_deeply($sess->{_sets}, ['rcPortAutoNegotiate.5=1'],
    'set_i_speed_admin__auto__sets_autonegotiate');
}

sub set_i_speed_admin__autoneg_on__disables_then_sets : Tests(1) {
  my $test = shift;

  my $sess = $test->_prime_setter_session('true');
  $test->{info}->set_i_speed_admin(1000, 5);
  cmp_deeply($sess->{_sets},
    ['rcPortAutoNegotiate.5=2', 'rcPortAdminSpeed.5=3'],
    'set_i_speed_admin__autoneg_on__disables_then_sets');
}

sub set_i_duplex_admin : Tests(2) {
  my $test = shift;

  can_ok($test->{info}, 'set_i_duplex_admin');
  my $sess = $test->_prime_setter_session('true');
  $test->{info}->set_i_duplex_admin('full', 5);
  cmp_deeply($sess->{_sets},
    ['rcPortAutoNegotiate.5=2', 'rcPortAdminDuplex.5=2'],
    'set_i_duplex_admin__autoneg_on__disables_then_sets');
}

sub i_pvid : Tests(3) {
    my $test = shift;

    can_ok( $test->{info}, 'i_pvid' );

    $test->_prime_port_vlans(
        {   1 => { type => 'access', pvid => 315, vlans => [315] },
            2 => { type => 'trunk',  pvid => 319, vlans => [ 315, 319 ] },
        }
    );
    is_deeply(
        $test->{info}->i_pvid(),
        { 1 => 315, 2 => 319 },
        'PVID of every port'
    );

    # Read back from the device after set_i_pvid
    $test->{info}{sess}{Data}{'RAPID-CITY::rcVlanPortDefaultVlanId'}
        = { 2 => 315 };
    is( $test->{info}->i_pvid(2)->{2}, 315, 'PVID of one port' );
}

1;
