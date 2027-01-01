# SNMP::Info::Layer3::Extreme - SNMP Interface to Extreme devices
#
# Copyright (c) 2012 Eric Miller
#
# Copyright (c) 2002,2003 Regents of the University of California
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

package SNMP::Info::Layer3::Extreme;

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer3;
use SNMP::Info::MAU;
use SNMP::Info::EDP;

@SNMP::Info::Layer3::Extreme::ISA
    = qw/SNMP::Info::Layer3 SNMP::Info::MAU
    SNMP::Info::EDP Exporter/;
@SNMP::Info::Layer3::Extreme::EXPORT_OK = qw//;

our ($VERSION, %GLOBALS, %FUNCS, %MIBS, %MUNGE);

$VERSION = '3.986002';

%MIBS = (
    %SNMP::Info::Layer3::MIBS,
    %SNMP::Info::MAU::MIBS,
    %SNMP::Info::EDP::MIBS,
    'EXTREME-BASE-MIB'           => 'extremeAgent',
    'EXTREME-SYSTEM-MIB'         => 'extremeSystem',
    'EXTREME-FDB-MIB'            => 'extremeFdbMacFdbMacAddress',
    'EXTREME-VLAN-MIB'           => 'extremeVlan',
    'EXTREME-POE-MIB'            => 'extremePethSystemAdminEnable',
    'EXTREME-STP-EXTENSIONS-MIB' => 'extremeStpDomainBridgeId',
    'EXTREME-PORT-MIB'           => 'extremePortLoadshare2Status',
    'EXTREME-MLAG-MIB'           => 'extremeMlagPeerIP',
);

%GLOBALS = (
    %SNMP::Info::Layer3::GLOBALS,
    %SNMP::Info::MAU::GLOBALS,
    %SNMP::Info::EDP::GLOBALS,
    'serial1'        => 'extremeSystemID.0',
    'temp'           => 'extremeCurrentTemperature',
    'ps1_status_old' => 'extremePrimaryPowerOperational.0',
    'ps1_status_new' => 'extremePowerSupplyStatus.1',
    'ps2_status_old' => 'extremeRedundantPowerStatus.0',
    'ps2_status_new' => 'extremePowerSupplyStatus.2',
    'mac'            => 'dot1dBaseBridgeAddress',
);

%FUNCS = (
    %SNMP::Info::Layer3::FUNCS,
    %SNMP::Info::MAU::FUNCS,
    %SNMP::Info::EDP::FUNCS,
    'fan_state' => 'extremeFanOperational',
    # EXTREME-FDB-MIB:extremeFdbMacFdbTable
    'ex_fw_mac'    => 'extremeFdbMacFdbMacAddress',
    'ex_fw_port'   => 'extremeFdbMacFdbPortIfIndex',
    'ex_fw_status' => 'extremeFdbMacFdbStatus',
    # EXTREME-FDB-MIB:extremeFdbMacExosFdbTable
    'ex_exos_fw_port'   => 'extremeFdbMacExosFdbPortIfIndex',
    'ex_exos_fw_status' => 'extremeFdbMacExosFdbStatus',
    # EXTREME-VLAN-MIB:extremeVlanIfTable
    'ex_vlan_descr'     => 'extremeVlanIfDescr',
    'ex_vlan_global_id' => 'extremeVlanIfGlobalIdentifier',
    'ex_vlan_id'        => 'extremeVlanIfVlanId',
    # EXTREME-VLAN-MIB:extremeVlanEncapsIfTable
    'ex_vlan_encap_tag' => 'extremeVlanEncapsIfTag',
    # EXTREME-VLAN-MIB:extremeVlanOpaqueTable
    'ex_vlan_untagged'  => 'extremeVlanOpaqueUntaggedPorts',
    'ex_vlan_tagged'    => 'extremeVlanOpaqueTaggedPorts',
    # EXTREME-POE-MIB::extremePethPseSlotTable
    'peth_power_watts'  => 'extremePethSlotPowerLimit',
    # EXTREME-POE-MIB::extremePethPsePortTable
    'peth_port_power'   => 'extremePethPortMeasuredPower',
    # EXTREME-STP-EXTENSIONS-MIB::extremeStpDomainTable
    'stp_i_time'      => 'extremeStpDomainTimeSinceTopologyChange',
    'stp_i_ntop'      => 'extremeStpDomainTopChanges',
    'stp_i_root'      => 'extremeStpDomainDesignatedRoot',
    'stp_i_root_port' => 'extremeStpDomainRootPortIfIndex',
    'stp_i_priority'  => 'extremeStpDomainBridgePriority',
    'ex_stp_i_mac'    => 'extremeStpDomainBridgeId',
    'ex_stp_i_name'   => 'extremeStpDomainStpdName',
    'ex_stp_i_tag'    => 'extremeStpDomainStpdTag',
    # EXTREME-STP-EXTENSIONS-MIB::extremeStpPortTable
    'stp_p_priority' => 'extremeStpPortPortPriority',
    'stp_p_state'    => 'extremeStpPortPortState',
    'stp_p_enable'   => 'extremeStpPortStpEnabled',
    'stp_p_cost'     => 'extremeStpPortPathCost',
    'stp_p_root'     => 'extremeStpPortDesignatedRoot',
    'stp_p_bridge'   => 'extremeStpPortDesignatedBridge',
    'stp_p_port'     => 'extremeStpPortDesignatedPort',
    'ex_stp_p_mode'  => 'extremeStpPortPortMode',
    # EXTREME-STP-EXTENSIONS-MIB::extremeStpVlanPortTable
    'ex_stp_vlan_mask' => 'extremeStpVlanPortPortMask',
    # EXTREME-PORT-MIB::extremePortLoadshare2Table
    'ex_loadshare' => 'extremePortLoadshare2Status',
    # EXTREME-MLAG-MIB::extremeMlagPeerTable
    'ex_mlag_peer_ip'       => 'extremeMlagPeerIP',
    'ex_mlag_peer_status'   => 'extremeMlagPeerCheckPointStatus',
    'ex_mlag_peer_lacp_mac' => 'extremeMlagPeerOperLacpMac',
    # EXTREME-MLAG-MIB::extremeMlagPortTable
    'ex_mlag_port_id'    => 'extremeMlagPortId',
    'ex_mlag_port_peer'  => 'extremeMlagPortPeer',
    'ex_mlag_port_state' => 'extremeMlagPortLocalLinkStatus',
);

%MUNGE = (

    # Inherit all the built in munging
    %SNMP::Info::Layer3::MUNGE,
    %SNMP::Info::MAU::MUNGE,
    %SNMP::Info::EDP::MUNGE,
    'ex_fw_mac'        => \&SNMP::Info::munge_mac,
    'ex_mlag_peer_ip'       => \&SNMP::Info::munge_inetaddress,
    'ex_mlag_peer_lacp_mac' => \&SNMP::Info::munge_mac,
    'ps1_status_old'   => \&munge_true_ok,
    'ps1_status_new'   => \&munge_power_stat,
    'ps2_status_old'   => \&munge_power_stat,
    'ps2_status_new'   => \&munge_power_stat,
    'fan_state'        => \&munge_true_ok,
    'ex_vlan_untagged' => \&SNMP::Info::munge_port_list,
    'ex_vlan_tagged'   => \&SNMP::Info::munge_port_list,
    'ex_stp_i_mac'     => \&SNMP::Info::munge_prio_mac,
    'stp_i_root'       => \&SNMP::Info::munge_prio_mac,
    'stp_p_root'       => \&SNMP::Info::munge_prio_mac,
    'stp_p_bridge'     => \&SNMP::Info::munge_prio_mac,
    'stp_p_port'       => \&SNMP::Info::munge_prio_port,
);

# Method OverRides

*SNMP::Info::Layer3::Extreme::i_duplex = \&SNMP::Info::MAU::mau_i_duplex;
*SNMP::Info::Layer3::Extreme::i_duplex_admin
    = \&SNMP::Info::MAU::mau_i_duplex_admin;

# extremePortLoadshare2Table is indexed master.member; the master is a port
# of the group and has a row for itself
sub agg_ports {
    my $extreme = shift;

    my $loadshare = $extreme->ex_loadshare() || {};
    my %member_of;
    foreach my $iid ( keys %$loadshare ) {
        my ( $master, $member ) = split /\./, $iid;
        next unless defined $member;
        $member_of{$member} = $master;
    }
    return \%member_of;
}

sub _agg_ports_walked { return qw/ex_loadshare/ }

# The peer table is indexed by the peer name, a string
sub _ex_mlag_peer_name {
    my $iid = shift;

    return $iid unless $iid =~ /^\d+(?:\.\d+)+$/;
    my ( $length, @codes ) = split /\./, $iid;
    return $iid unless $length == scalar @codes;
    return join '', map { chr } @codes;
}

# EXOS 33.6 serves extremeMlagPeerIP as text ("192.0.2.2"), which the
# binary InetAddress munge reads as nothing
sub _ex_text_address {
    my $raw = shift;

    return unless defined $raw;
    return $raw if $raw =~ /^\d{1,3}(?:\.\d{1,3}){3}$/;
    return $raw
        if $raw =~ /\A[0-9a-fA-F:.]{2,45}\z/ and ( $raw =~ tr/:// ) >= 2;
    return;
}

sub _lag_vendor_walked {
    return qw/ex_loadshare ex_mlag_peer_ip ex_mlag_peer_status
        ex_mlag_peer_lacp_mac ex_mlag_port_id ex_mlag_port_peer
        ex_mlag_port_state/;
}

sub _lag_vendor_domains {
    my $extreme = shift;

    my %columns = (
        peer   => [ ex_mlag_peer_ip     => 'extremeMlagPeerIP' ],
        status => [
            ex_mlag_peer_status => 'extremeMlagPeerCheckPointStatus'
        ],
        system_mac => [
            ex_mlag_peer_lacp_mac => 'extremeMlagPeerOperLacpMac'
        ],
    );
    my $peers = $extreme->ex_mlag_peer_ip() || {};
    my $text_peers = $extreme->ex_mlag_peer_ip_raw() || {};
    my $domains = {};
    foreach my $iid ( keys %$peers ) {
        my $domain = { kind => 'mlag', sources => {} };
        foreach my $field ( keys %columns ) {
            my ( $method, $leaf ) = @{ $columns{$field} };
            $domain->{$field} = ( $extreme->$method() || {} )->{$iid};
            $domain->{$field} = _ex_text_address( $text_peers->{$iid} )
                if $field eq 'peer' and !$domain->{$field};
            $domain->{sources}{$field} = 'EXTREME-MLAG-MIB::' . $leaf
                if defined $domain->{$field};
        }
        $domains->{ _ex_mlag_peer_name($iid) } = $domain;
    }
    return $domains;
}

sub _lag_vendor_groups {
    my ( $extreme, $groups ) = @_;

    $extreme->_ex_mlag_ports($groups);
    return;
}

sub _ex_mlag_ports {
    my ( $extreme, $groups ) = @_;

    my $ids    = $extreme->ex_mlag_port_id()    || {};
    my $peers  = $extreme->ex_mlag_port_peer()  || {};
    my $states = $extreme->ex_mlag_port_state() || {};
    foreach my $port ( keys %$ids ) {
        my $aggregate = _ex_aggregate_of( $groups, $port );
        my $members = $aggregate ? $groups->{$aggregate}{members} : {};
        if ( !scalar keys %$members ) {
            $aggregate = $port;
            $extreme->_lag_place_members( $groups, $port, { $port => 1 },
                'EXTREME-MLAG-MIB::extremeMlagPortLocalPortIfIndex' );
        }
        $groups->{$aggregate}{mc} = {
            kind   => 'mlag',
            group  => $ids->{$port},
            domain => $peers->{$port},
            state  => $states->{$port},
        };
        $groups->{$aggregate}{sources}{mc}
            = 'EXTREME-MLAG-MIB::extremeMlagPortId';
    }
    return;
}

# The MLAG port is the aggregate's master or a single member of it
sub _ex_aggregate_of {
    my ( $groups, $port ) = @_;

    return $port if $groups->{$port};
    foreach my $aggregate ( keys %$groups ) {
        return $aggregate if $groups->{$aggregate}{members}{$port};
    }
    return;
}

sub model {
    my $extreme = shift;
    my $id      = $extreme->id();

    unless ( defined $id ) {
        print
            " SNMP::Info::Layer3::Extreme::model() - Device does not support sysObjectID\n"
            if $extreme->debug();
        return;
    }

    my $model = SNMP::Info::_translate_oid($id);

    return $id unless defined $model;

    return $model;
}

sub vendor {
    return 'extreme';
}

sub os {
    my $extreme = shift;
    my $desc = $extreme->description();

    if ( $desc =~ /xos/i ) {
        return 'xos';
    }

    return 'extremeware';
}


sub os_ver {
    my $extreme = shift;
    my $descr   = $extreme->description();
    return unless defined $descr;

    if ( $descr =~ m/Version\s+([^ ]+)/i ) {
        return $1;
    }

    return;
}

#
# ifName is a nice concise port name on Extreme devices.
# Layer3.pm defaults to i_description, which is verbose
# and has spaces.  However, ifName has the IP address
# assigned for router interfaces, so we use ifDescr
# for those.
sub interfaces {
    my $extreme       = shift;
    my $partial       = shift;
    my $i_name        = $extreme->orig_i_name($partial);
    my $i_description = $extreme->orig_i_description($partial);
    my $interfaces    = {};
    foreach my $idx ( keys %$i_name ) {
        if ( $i_name->{$idx} =~ /\([0-9.]+\)/ ) {
            $interfaces->{$idx} = $i_description->{$idx};
        }
        else {
            $interfaces->{$idx} = $i_name->{$idx};
        }
    }
    return $interfaces;
}

#
# Ignore VLAN meta-interfaces and loopback
sub i_ignore {
    my $extreme = shift;
    my $partial = shift;

    my $i_description = $extreme->i_description($partial) || {};

    my %i_ignore;
    foreach my $if ( keys %$i_description ) {
        if ( $i_description->{$if}
            =~ /^(802.1Q Encapsulation Tag \d+|VLAN \d+|lo\d+|VirtualRouter\d+)/i )
        {
            $i_ignore{$if}++;
        }
    }
    return \%i_ignore;
}

# When we use the extreme_fw_* objects, we're not using BRIDGE-MIB.
# Either way, Extreme uses a 1:1 mapping of bridge interface ID to
# ifIndex.
sub bp_index {
    my $extreme  = shift;

    my $bindex = $extreme->SUPER::bp_index();
    return $bindex if (keys %$bindex);

    my $if_index = $extreme->i_index();

    my %bp_index;
    foreach my $iid ( keys %$if_index ) {
        $bp_index{$iid} = $iid;
    }
    return \%bp_index;
}

sub munge_true_ok {
    my $val = shift;
    return unless defined($val);
    return "OK"     if ( $val eq 'true' );
    return "Not OK" if ( $val eq 'false' );
    return $val;
}

sub munge_power_stat {
    my $val = shift;
    return unless defined($val);
    $val =~ s/^present//;
    $val =~ s/^not/Not /i;
    return $val;
}

sub ps1_status {
    my $extreme    = shift;
    my $ps1_status = $extreme->ps1_status_new();
    return $ps1_status || $extreme->ps1_status_old();
}

sub ps2_status {
    my $extreme    = shift;
    my $ps2_status = $extreme->ps2_status_new();
    return $ps2_status || $extreme->ps2_status_old();
}

sub fan {
    my $extreme   = shift;
    my $fan_state = $extreme->fan_state();
    my $ret       = "";
    my $s         = "";
    foreach my $i ( sort { $a <=> $b } keys %$fan_state ) {
        $ret .= $s . $i . ": " . $fan_state->{$i};
        $s = ", ";
    }
    return if ( $s eq "" );
    return $ret;
}

# For xos based VLAN functions we need to know how the ports are indexed
# default is slot * 1000, but some older switches start at 1
sub _slot_factor {
    my $extreme = shift;

    my $index = $extreme->i_index();

    return 1 if (exists $index->{1} && $index->{1} == 1);
    return 1000;
}

# Entries of extremeFdbMacExosFdbTable by index, MAC then VLAN ifIndex. EXOS
# leaves Q-BRIDGE empty, and its BRIDGE-MIB table has no VLAN and one port per
# MAC. Empty when Q-BRIDGE has rows, or when no port is a known ifIndex. All
# fw_* methods and qb_fw_vlan read this one result, so their keys match.
sub _exos_fdb {
    my $extreme = shift;

    return $extreme->{_exos_fdb} if $extreme->{_exos_fdb};

    my %fdb;
    my $ports
        = keys %{ $extreme->qb_fw_port() || {} }
        ? {}
        : $extreme->ex_exos_fw_port() || {};
    if ( keys %$ports ) {
        my $status      = $extreme->ex_exos_fw_status() || {};
        my $vlan_ids    = $extreme->ex_vlan_id()        || {};
        my %bridge_port = reverse %{ $extreme->bp_index() };
        foreach my $idx ( keys %$ports ) {

            # Port 0, not learned, has no bridge port either
            my $port = $bridge_port{ $ports->{$idx} };
            next unless defined $port;

            my @mac  = split /\./, $idx;
            my $vlan = pop @mac;
            $fdb{$idx} = {
                mac    => join( ':', map { sprintf '%02x', $_ } @mac ),
                port   => $port,
                status => $status->{$idx},
                vlan   => $vlan_ids->{$vlan},
            };
        }
    }
    return $extreme->{_exos_fdb} = \%fdb;
}

# One field of _exos_fdb by index, without the entries lacking it.
sub _exos_fdb_column {
    my ( $extreme, $field ) = @_;

    my $fdb = $extreme->_exos_fdb();
    return {
        map  { $_ => $fdb->{$_}{$field} }
        grep { defined $fdb->{$_}{$field} } keys %$fdb
    };
}

# Q-BRIDGE first, then the EXOS table, then BRIDGE-MIB, then the older vendor
# table, ex_fw_*(), which some versions of the Extreme firmware have.
sub fw_mac {
    my $extreme = shift;

    return $extreme->_exos_fdb_column('mac')
        if keys %{ $extreme->_exos_fdb() };

    my $fw_m = $extreme->SUPER::fw_mac();
    return $fw_m if (keys %$fw_m);

    return $extreme->ex_fw_mac();
}

sub fw_port {
    my $extreme = shift;

    return $extreme->_exos_fdb_column('port')
        if keys %{ $extreme->_exos_fdb() };

    my $fw_p = $extreme->SUPER::fw_port();
    return $fw_p if (keys %$fw_p);

    return $extreme->ex_fw_port();
}

sub fw_status {
    my $extreme   = shift;

    return $extreme->_exos_fdb_column('status')
        if keys %{ $extreme->_exos_fdb() };

    my $fw_s = $extreme->SUPER::fw_status();
    return $fw_s if (keys %$fw_s);

    return $extreme->ex_fw_status();
}

sub qb_fw_vlan {
    my $extreme = shift;
    my $partial = shift;

    return $extreme->_exos_fdb_column('vlan')
        if keys %{ $extreme->_exos_fdb() };

    return $extreme->SUPER::qb_fw_vlan($partial);
}

# Mapping the virtual VLAN interfaces:
# The virtual VLAN interfaces in extremeVlanIfTable
#  are the higher layer above the interfaces that are
#  untagged, and also above an interface in
#  extremeVlanEncapsIfTable that does the encapsulation.
# Note that it's possible to have a VLAN defined that
#  does not have a tag, if it has all native interfaces.
#  To represent this, we use a negative version of the
#  internal VLAN ID (the deprecated extremeVlanIfGlobalIdentifier)
sub _if2tag {
    my $extreme    = shift;
    my $partial    = shift;
    my $stack      = shift || $extreme->ifStackStatus($partial);
    my $encap_tag  = $extreme->ex_vlan_encap_tag();
    my $vlan_descr = $extreme->ex_vlan_descr();

    my $stackmap = {};
    foreach my $idx ( keys %$stack ) {
        my ( $higher, $lower ) = split( /\./, $idx );
        $stackmap->{$higher}->{$lower} = $stack->{$idx};
    }

    my %if2tag = ();
    my $missed = 0;
    foreach my $if ( keys %$vlan_descr ) {
        $if2tag{$if} = -1;
        foreach my $tagif ( keys %$encap_tag ) {
            if ( defined( $stackmap->{$if}->{$tagif} )
                && $stackmap->{$if}->{$tagif} eq 'active' )
            {
                $if2tag{$if} = $encap_tag->{$tagif};
            }
        }
        if ( $if2tag{$if} == -1 ) {
            $missed++;
        }
    }
    if ($missed) {
        my $global_id = $extreme->ex_vlan_id();
        foreach my $if ( keys %if2tag ) {
            $if2tag{$if} = -$global_id->{$if}
                if ( $if2tag{$if} == -1 && defined( $global_id->{$if} ) );
        }
    }
    return \%if2tag;
}

# No partial support in v_name or v_index, because the obvious partial
# is the VLAN ID and the index here is the ifIndex of
# the VLAN interface.
sub v_name {
    my $extreme = shift;

    my $names = $extreme->ex_vlan_descr() || {};
    return $names if scalar keys %$names;
    return $extreme->qb_v_name() || {};
}

sub v_index {
    my $extreme = shift;

    my $names = $extreme->ex_vlan_descr() || {};
    return $extreme->SUPER::v_index() unless scalar keys %$names;
    return $extreme->ex_vlan_id || $extreme->_if2tag();
}

sub i_vlan {
    my $extreme    = shift;
    my $partial    = shift;

    # Some devices support Q-Bridge, if so short circuit and return it
    my $q_bridge = $extreme->SUPER::i_vlan($partial);
    return $q_bridge if (keys %$q_bridge);

    # Next we try extremeVlanOpaqueTable
    my $xos = $extreme->_xos_i_vlan($partial);
    return $xos if (keys %$xos);

    # Try older ifStack method
    my $extremeware = $extreme->_extremeware_i_vlan($partial);
    return $extremeware if (keys %$extremeware);

    return;
}

sub i_pvid { goto &i_vlan }

sub _xos_i_vlan {
    my $extreme = shift;
    my $partial = shift;

    my $index   = $extreme->i_index();
    my $vlans   = $extreme->ex_vlan_id() || {};
    my $slotx   = $extreme->_slot_factor() || 1000;
    my $u_ports = $extreme->ex_vlan_untagged() || {};

    my $i_vlan = {};
    foreach my $idx ( keys %$u_ports ) {
        next unless ( defined $u_ports->{$idx} );
        my $portlist = $u_ports->{$idx};
        my $ret      = [];

        my ( $vlan_if, $slot ) = $idx =~ /^(\d+)\.(\d+)/;
        my $vlan = $vlans->{$vlan_if} || '';

        # Convert portlist bit array to bp_index array
        for ( my $i = 0; $i <= $#$portlist; $i++ ) {
            push( @{$ret}, ( $slotx * $slot + $i + 1 ) )
                if ( @$portlist[$i] );
        }

        #Create HoA ifIndex -> VLAN array
        foreach my $port ( @{$ret} ) {
            my $ifindex = $index->{$port};
            next unless ( defined($ifindex) );    # shouldn't happen
            next if ( defined $partial and $ifindex !~ /^$partial$/ );
            $i_vlan->{$ifindex} = $vlan;
        }
    }
    return $i_vlan;
}

sub _extremeware_i_vlan {
    my $extreme    = shift;
    my $partial    = shift;
    my $stack      = $extreme->ifStackStatus($partial);
    my $encap_tag  = $extreme->ex_vlan_encap_tag();
    my $vlan_descr = $extreme->ex_vlan_descr();
    my $stackmap   = {};
    foreach my $idx ( keys %$stack ) {
        my ( $higher, $lower ) = split( /\./, $idx );
        $stackmap->{$higher}->{$lower} = $stack->{$idx};
    }
    my $if2tag = $extreme->_if2tag( $partial, $stack );

    #
    # Now that we've done all that mapping work, we can map the
    #   ifStack indexes.
    my %i_vlan = ();
    foreach my $if ( keys %$if2tag ) {
        foreach my $lowif ( keys %{ $stackmap->{$if} } ) {
            $i_vlan{$lowif} = $if2tag->{$if};
        }
    }
    return \%i_vlan;
}

sub i_vlan_membership {
    my $extreme = shift;
    my $partial = shift;

    # Some devices support Q-Bridge, if so short circuit and return it
    my $q_bridge = $extreme->SUPER::i_vlan_membership($partial);
    return $q_bridge if (ref {} eq ref $q_bridge and scalar keys %$q_bridge);

    # Next we try extremeVlanOpaqueTable
    my $xos = $extreme->_xos_i_vlan_membership($partial);
    return $xos if (ref {} eq ref $xos and scalar keys %$xos);

    # Try older ifStack method
    my $extremeware = $extreme->_extremeware_i_vlan_membership($partial);
    return $extremeware if (ref {} eq ref $extremeware and scalar keys %$extremeware);

    return;
}

sub _xos_i_vlan_membership {
    my $extreme = shift;
    my $partial = shift;

    my $index   = $extreme->i_index();
    my $vlans   = $extreme->ex_vlan_id();
    my $slotx   = $extreme->_slot_factor() || 1000;
    my $u_ports = $extreme->ex_vlan_untagged() || {};
    my $t_ports = $extreme->ex_vlan_tagged() || {};

    my $i_vlan_membership = {};
    foreach my $idx ( keys %$u_ports ) {
        next unless ( defined $u_ports->{$idx} );
        my $u_portlist = $u_ports->{$idx};
        my $t_portlist = $t_ports->{$idx};
        my $ret        = [];

        my ( $vlan_if, $slot ) = $idx =~ /^(\d+)\.(\d+)/;
        my $vlan = $vlans->{$vlan_if} || '';

        foreach my $portlist ( $u_portlist, $t_portlist ) {

            # Convert portlist bit array to bp_index array
            for ( my $i = 0; $i <= $#$portlist; $i++ ) {
                push( @{$ret}, ( $slotx * $slot + $i + 1 ) )
                    if ( @$portlist[$i] );
            }
        }

        #Create HoA ifIndex -> VLAN array
        foreach my $port ( @{$ret} ) {
            my $ifindex = $index->{$port};
            next unless ( defined($ifindex) );    # shouldn't happen
            next if ( defined $partial and $ifindex !~ /^$partial$/ );
            push( @{ $i_vlan_membership->{$ifindex} }, $vlan );
        }
    }
    return $i_vlan_membership;
}

sub _extremeware_i_vlan_membership {
    my $extreme    = shift;
    my $partial    = shift;
    my $stack      = $extreme->ifStackStatus($partial);
    my $encap_tag  = $extreme->ex_vlan_encap_tag();
    my $vlan_descr = $extreme->ex_vlan_descr();
    my $stackmap   = {};
    foreach my $idx ( keys %$stack ) {
        my ( $higher, $lower ) = split( /\./, $idx );
        $stackmap->{$higher}->{$lower} = $stack->{$idx};
    }
    my $if2tag = $extreme->_if2tag( $partial, $stack );

    #
    # Now that we've done all that mapping work, we can map the
    #   ifStack indexes.
    my %i_vlan_membership = ();
    foreach my $if ( keys %$if2tag ) {
        foreach my $lowif ( keys %{ $stackmap->{$if} } ) {
            push( @{ $i_vlan_membership{$lowif} }, $if2tag->{$if} );
        }
    }

    #
    # Now add all the tagged ports.
    foreach my $if ( keys %$encap_tag ) {
        foreach my $lowif ( keys %{ $stackmap->{$if} } ) {
            push( @{ $i_vlan_membership{$lowif} }, $encap_tag->{$if} );
        }
    }
    return \%i_vlan_membership;
}

sub i_vlan_membership_untagged {
    my $extreme = shift;
    my $partial = shift;

    # Some devices support Q-Bridge, if so short circuit and return it
    my $q_bridge = $extreme->SUPER::i_vlan_membership_untagged($partial);
    return $q_bridge if (ref {} eq ref $q_bridge and scalar keys %$q_bridge);

    # Next we try extremeVlanOpaqueTable
    my $xos = $extreme->_xos_i_vlan_membership_untagged($partial);
    return $xos if (ref {} eq ref $xos and scalar keys %$xos);

    # Try older ifStack method
    my $extremeware = $extreme->_extremeware_i_vlan_membership_untagged($partial);
    return $extremeware if (ref {} eq ref $extremeware and scalar keys %$extremeware);

    return;
}

sub _xos_i_vlan_membership_untagged {
    my $extreme = shift;
    my $partial = shift;

    my $index   = $extreme->i_index();
    my $vlans   = $extreme->ex_vlan_id();
    my $slotx   = $extreme->_slot_factor() || 1000;
    my $u_ports = $extreme->ex_vlan_untagged() || {};

    my $i_vlan_membership = {};
    foreach my $idx ( keys %$u_ports ) {
        next unless ( defined $u_ports->{$idx} );
        my $u_portlist = $u_ports->{$idx};
        my $ret        = [];

        my ( $vlan_if, $slot ) = $idx =~ /^(\d+)\.(\d+)/;
        my $vlan = $vlans->{$vlan_if} || '';

        foreach my $portlist ( $u_portlist ) {

            # Convert portlist bit array to bp_index array
            for ( my $i = 0; $i <= $#$portlist; $i++ ) {
                push( @{$ret}, ( $slotx * $slot + $i + 1 ) )
                    if ( @$portlist[$i] );
            }
        }

        #Create HoA ifIndex -> VLAN array
        foreach my $port ( @{$ret} ) {
            my $ifindex = $index->{$port};
            next unless ( defined($ifindex) );    # shouldn't happen
            next if ( defined $partial and $ifindex !~ /^$partial$/ );
            push( @{ $i_vlan_membership->{$ifindex} }, $vlan );
        }
    }
    return $i_vlan_membership;
}

# Assuming Cisco-like trunk behavior that native VLAN is transmitted untagged
sub _extremeware_i_vlan_membership_untagged {
    my $extreme  = shift;
    my $partial = shift;

    my $vlans = $extreme->_extremeware_i_vlan($partial);
    my $i_vlan_membership = {};
    foreach my $port (keys %$vlans) {
        my $vlan = $vlans->{$port};
        push( @{ $i_vlan_membership->{$port} }, $vlan );
    }

    return $i_vlan_membership;
}

# VLAN management.
# See extreme-vlan.mib for a detailed description of
# Extreme's use of ifStackTable and EXTREME-VLAN-MIB.
# EXOS no longer has those tables, so it is managed through Q-BRIDGE-MIB.

sub _has_vlan_encaps {
    my $extreme   = shift;
    my $encap_tag = $extreme->ex_vlan_encap_tag() || {};
    return scalar keys %$encap_tag;
}

sub set_i_vlan {
    my $extreme = shift;
    return $extreme->_qb_set_i_vlan( 0, @_ )
        unless $extreme->_has_vlan_encaps();
    return $extreme->_extreme_set_i_vlan( 0, @_ );
}

sub set_i_pvid {
    my $extreme = shift;
    return $extreme->_qb_set_i_vlan( 1, @_ )
        unless $extreme->_has_vlan_encaps();
    return $extreme->_extreme_set_i_vlan( 1, @_ );
}

sub _qb_bridge_port {
    my ( $extreme, $ifindex ) = @_;
    my $bp_index = $extreme->bp_index() || {};
    my %if_bp    = reverse %$bp_index;

    my $bp = $if_bp{$ifindex};
    $extreme->error_throw(
        "ifIndex $ifindex is not a bridge port, so its VLANs cannot be set")
        unless defined $bp;
    return $bp;
}

# Read from the device, as another setter may have changed the cached list
sub _qb_port_in_list {
    my ( $extreme, $method, $vlan_id, $bp ) = @_;
    my $lists = $extreme->$method($vlan_id) || {};
    my $list  = $lists->{$vlan_id}  || [];
    return $list->[ $bp - 1 ];
}

sub _qb_port_is_tagged {
    my ( $extreme, $vlan_id, $bp ) = @_;
    return
        unless $extreme->_qb_port_in_list( 'qb_v_egress', $vlan_id, $bp );
    return !$extreme->_qb_port_in_list( 'qb_v_untagged', $vlan_id, $bp );
}

sub _qb_set_egress {
    my ( $extreme, $vlan_id, $bp, $member ) = @_;
    my $egress = $extreme->qb_v_egress($vlan_id) || {};

    unless ( defined $egress->{$vlan_id} ) {
        $extreme->error_throw(
            "VLAN $vlan_id does not exist in dot1qVlanStaticEgressPorts; create it on the device first"
        );
        return;
    }
    my $portlist = $extreme->modify_port_list( [ @{ $egress->{$vlan_id} } ],
        $bp - 1, $member );
    return $extreme->set_qb_v_egress( $portlist, $vlan_id );
}

# Writing dot1qPvid moves the port's untagged membership to the new VLAN.
# A VLAN already tagged on the port would stay tagged, leaving the port
# with no untagged VLAN, so set_i_vlan removes the tag first.
sub _qb_set_i_vlan {
    my ( $extreme, $is_pvid, $vlan_id, $ifindex ) = @_;
    my $bp = $extreme->_qb_bridge_port($ifindex);
    return unless defined $bp;

    if ( $extreme->_qb_port_is_tagged( $vlan_id, $bp ) ) {
        if ($is_pvid) {
            $extreme->error_throw(
                "VLAN $vlan_id is tagged on ifIndex $ifindex and cannot also be its PVID; use set_i_vlan to make it the untagged VLAN"
            );
            return;
        }
        return unless $extreme->_qb_set_egress( $vlan_id, $bp, '0' );
    }
    return $extreme->set_qb_i_vlan( $vlan_id, $bp );
}

sub _qb_set_i_vlan_tagged {
    my ( $extreme, $member, $vlan_id, $ifindex ) = @_;
    my $bp = $extreme->_qb_bridge_port($ifindex);
    return unless defined $bp;

    if ( $extreme->_qb_port_in_list( 'qb_v_untagged', $vlan_id, $bp ) ) {
        $extreme->error_throw(
            "VLAN $vlan_id is untagged on ifIndex $ifindex; use set_i_vlan to change the untagged VLAN"
        );
        return;
    }
    return $extreme->_qb_set_egress( $vlan_id, $bp, $member );
}

# set_i_vlan implicitly turns off any encapsulation
# set_i_pvid retains any encapsulation
# otherwise they do the same: set the unencapsulated
# vlan ID.
# First arg to _set_i_vlan is whether or not to turn
# off any encapsulation.
sub _extreme_set_i_vlan {
    my $extreme = shift;
    my ( $is_pvid, $vlan_id, $ifindex ) = @_;
    my $encap_tag = $extreme->ex_vlan_encap_tag();

    # The inverted stack MIB would make this easier, since
    # we need to find the vlan interface
    # that's stacked above $ifindex.
    my $cur_stack = $extreme->ifStackStatus();

    #
    # create inverted stack
    my $invstack;
    foreach my $idx ( keys %$cur_stack ) {
        my ( $higher, $lower ) = split( /\./, $idx );
        $invstack->{$lower}->{$higher} = $cur_stack->{$idx};
    }

    # create vlan tag -> encap interface map
    my %encapif = reverse %$encap_tag;

    # now find encap interface from tag
    my $encapidx = $encapif{$vlan_id};
    if ( !defined($encapidx) ) {
        $extreme->error_throw(
            "can't map $vlan_id to encapsulation interface");
        return;
    }

    # now find vlan interface stacked above encap
    my @abovevlan = keys %{ $invstack->{$encapidx} };
    if ( @abovevlan != 1 ) {
        $extreme->error_throw(
            "can't map encap interface $encapidx for $vlan_id to encapsulation interface"
        );
        return;
    }
    my $vlanidx = $abovevlan[0];
    my $rv;

    # Delete old VLAN mapping
    foreach my $oldidx ( keys %{ $invstack->{$ifindex} } ) {
        if ( $is_pvid && defined( $encap_tag->{$oldidx} ) ) {
            next;    # Don't delete tagged mappings
        }
        $rv = $extreme->set_ifStackStatus( "destroy",
            $oldidx . "." . $ifindex );
        unless ($rv) {
            $extreme->error_throw(
                "Unable to remove $ifindex from old VLAN index $oldidx");
            return;
        }
    }

    # Add new VLAN mapping
    $rv = $extreme->set_ifStackStatus( "createAndGo",
        $vlanidx . "." . $ifindex );
    unless ($rv) {
        $extreme->error_throw(
            "Unable to add new VLAN index $vlanidx to ifIndex $ifindex");
        return;
    }

# XXX invalidate cache of ifstack?
# XXX Info.pm library function for this?
# XXX set_ should do invalidation?
# $store = $extreme->store(); delete $store->{ifStackStatus}; $extreme->store($store);
# $extreme->{_ifStackStatus} = 0;
    return $rv;
}

sub set_remove_i_vlan_tagged {
    my $extreme = shift;
    return $extreme->_qb_set_i_vlan_tagged( '0', @_ )
        unless $extreme->_has_vlan_encaps();

    my ( $vlan_id, $ifindex ) = @_;
    my $encap_tag = $extreme->ex_vlan_encap_tag();

    # create vlan tag -> encap interface map
    my %encapif = reverse %$encap_tag;

    # now find encap interface from tag
    my $encapidx = $encapif{$vlan_id};
    if ( !defined($encapidx) ) {
        $extreme->error_throw(
            "can't map $vlan_id to encapsulation interface");
        return;
    }
    my $rv = $extreme->set_ifStackStatus( "destroy",
        $encapidx . "." . $ifindex );
    unless ($rv) {
        $extreme->error_throw(
            "Unable to delete VLAN encap ifIndex $encapidx for VLAN $vlan_id from ifIndex $ifindex"
        );
        return;
    }

    # invalidate cache of ifstack?
    return $rv;
}

sub set_add_i_vlan_tagged {
    my $extreme = shift;
    return $extreme->_qb_set_i_vlan_tagged( '1', @_ )
        unless $extreme->_has_vlan_encaps();

    my ( $vlan_id, $ifindex ) = @_;
    my $encap_tag = $extreme->ex_vlan_encap_tag();

    # create vlan tag -> encap interface map
    my %encapif = reverse %$encap_tag;

    # now find encap interface from tag
    my $encapidx = $encapif{$vlan_id};
    if ( !defined($encapidx) ) {
        $extreme->error_throw(
            "can't map $vlan_id to encapsulation interface");
        return;
    }
    my $rv = $extreme->set_ifStackStatus( "createAndGo",
        $encapidx . "." . $ifindex );
    unless ($rv) {
        $extreme->error_throw(
            "Unable to add VLAN encap ifIndex $encapidx for VLAN $vlan_id to ifIndex $ifindex"
        );
        return;
    }

    # invalidate cache of ifstack?
    return $rv;
}

# LLDP uses the bridge index rather than ifIndex
sub lldp_if {
    my $extreme = shift;
    my $partial = shift;

    my $addr    = $extreme->lldp_rem_pid($partial) || {};
    my $b_index = $extreme->bp_index() || {};
    #my %r_i_descr = reverse %$i_descr;

    my %lldp_if;
    foreach my $key ( keys %$addr ) {
        my @aOID = split( '\.', $key );
        my $port = $aOID[1];
        next unless $port;

        my $idx = $b_index->{$port};

        $lldp_if{$key} = $idx;
    }
    return \%lldp_if;
}

# extremeStpDomainStpdInstance not accessible, so we need to extract from iid
sub stp_i_id {
    my $extreme  = shift;
    my $partial  = shift;

    my $stp_i_roots = $extreme->stp_i_root($partial);

    my %stp_i_id;
    foreach my $iid ( keys %$stp_i_roots ) {
        $stp_i_id{$iid} = $iid;
    }
    return \%stp_i_id;
}

# extremeStpDomainBridgeId returns priority and mac,
# for cross class compatibility we just need mac
sub stp_i_mac {
    my $extreme  = shift;
    my $partial  = shift;

    my $stp_i_bids = $extreme->ex_stp_i_mac($partial);

    my %stp_i_mac;
    foreach my $iid ( keys %$stp_i_bids ) {
        my $mac = $stp_i_bids->{$iid};
        next unless $mac;

        $mac =~ s/^([0-9A-F][0-9A-F]:){2}//;

        $stp_i_mac{$iid} = $mac;
    }
    return \%stp_i_mac;
}

# Break up the extremeStpPortEntry INDEX into Stpd Instance and IfIndex.
sub _ex_stpport_index {
    my $idx    = shift;
    my ( $id, $ifindex ) = split( /\./, $idx);
    return ($id, $ifindex);
}

# extremeStpPortPortIfIndex not-accessible, extract from iid
sub stp_p_id {
    my $extreme  = shift;
    my $partial  = shift;

    my $stp_port = $extreme->stp_p_root($partial);
    my $stp_p_id  = {};
    foreach my $idx ( keys %$stp_port ) {
        my ( $id, $ifindex ) = _ex_stpport_index($idx);
        $stp_p_id->{$idx} = $ifindex;
    }
    return $stp_p_id;
}

# extremeStpDomainStpdInstance not-accessible, extract from iid
sub stp_p_stg_id {
    my $extreme  = shift;
    my $partial  = shift;

    my $stp_port = $extreme->stp_p_root($partial);
    my $stp_p_stg_id  = {};
    foreach my $idx ( keys %$stp_port ) {
        my ( $id, $ifindex ) = _ex_stpport_index($idx);
        $stp_p_stg_id->{$idx} = $id;
    }
    return $stp_p_stg_id;
}

# stp_p_state here is extremeStpPortTable, keyed <instance>.<ifIndex>, which
# matches no bp_index key, so read BRIDGE-MIB directly.
sub i_stp_state {
    my $extreme = shift;
    my $partial = shift;

    my $bp_index    = $extreme->bp_index($partial);
    my $stp_p_state = $extreme->dot1dStpPortState($partial);

    my %i_stp_state;

    foreach my $index ( keys %$stp_p_state ) {
        my $state = $stp_p_state->{$index};
        my $iid   = $bp_index->{$index};
        next unless defined $iid;
        next unless defined $state;
        $i_stp_state{$iid} = $state;
    }

    return \%i_stp_state;
}

# Keeps the base from reporting the default tree: on EXOS the domains are
# the trees
sub _stp_default_is_common { return 0; }

# dot1dStpVersion: RSTP-MIB names 0 and 2 only, so 3 (MSTP) comes back bare
my %ex_stp_version = (
    0               => 'stp',
    'stpCompatible' => 'stp',
    2               => 'rstp',
    'rstp'          => 'rstp',
    3               => 'mstp',
);

sub _ex_stp_version {
    my $extreme = shift;

    my $version = $extreme->dot1dStpVersion();
    return unless defined $version;
    return $ex_stp_version{$version};
}

sub _ex_stp_pvst_instances {
    my $extreme = shift;

    my $modes = $extreme->ex_stp_p_mode() || {};
    my %pvst;
    foreach my $idx ( keys %$modes ) {
        next unless ( $modes->{$idx} || '' ) eq 'pvstp';
        my ($inst) = _ex_stpport_index($idx);
        $pvst{$inst} = 1;
    }
    return \%pvst;
}

sub hasMSTP {
    my $extreme = shift;
    return ( $extreme->_ex_stp_version() || '' ) eq 'mstp' ? 1 : 0;
}

sub hasRSTP {
    my $extreme = shift;
    return ( $extreme->_ex_stp_version() || '' ) eq 'rstp' ? 1 : 0;
}

sub hasPVST {
    my $extreme = shift;
    return keys %{ $extreme->_ex_stp_pvst_instances() } ? 1 : 0;
}

sub hasSTP {
    my $extreme = shift;

    return 0 unless ( $extreme->_ex_stp_version() || '' ) eq 'stp';
    my $names = $extreme->ex_stp_i_name() || {};
    my $pvst  = $extreme->_ex_stp_pvst_instances();
    return ( grep { !$pvst->{$_} } keys %$names ) ? 1 : 0;
}

sub stp_protocols {
    my $extreme = shift;

    my @protocols = grep {
        my $method = 'has' . uc $_;
        $extreme->$method();
    } qw/stp rstp mstp pvst/;
    return unless @protocols;
    return \@protocols;
}

sub stp_trees {
    my $extreme = shift;

    return unless $extreme->_stp_default_context_ok();
    return $extreme->{_stp_trees} if $extreme->{_stp_trees};

    my $names = $extreme->ex_stp_i_name() || {};
    return {} unless keys %$names;

    my $tags  = $extreme->ex_stp_i_tag()  || {};
    my $bids  = $extreme->ex_stp_i_mac()  || {};
    my $roots = $extreme->stp_i_root()    || {};
    my $pvst  = $extreme->_ex_stp_pvst_instances();
    my $version = $extreme->_ex_stp_version() || '';
    my $device_protocol
        = ( keys %$names == 1 and length $version ) ? $version : undef;
    my $measured = ( $extreme->os() || '' ) eq 'xos' ? 1 : 0;

    my %trees;
    foreach my $inst ( keys %$names ) {
        my $tree = {
            type           => 'domain',
            id             => $inst,
            name           => $names->{$inst},
            protocol       => $pvst->{$inst} ? 'pvst'
                : $version eq 'stp' ? 'stp'
                : $device_protocol,
            measured       => $measured,
            ports_complete => 1,
            contexts       => [ { kind => 'none' } ],
            bridge => scalar SNMP::Info::Bridge::_stp_decode_bridge_id(
                $bids->{$inst} ),
            root => scalar SNMP::Info::Bridge::_stp_decode_bridge_id(
                $roots->{$inst} ),
        };
        $tree->{vlan} = $tags->{$inst} if $tags->{$inst};
        $trees{"domain.$inst"} = $tree;
    }
    $extreme->{_stp_trees} = \%trees;
    return $extreme->{_stp_trees};
}

sub stp_tree_ports {
    my $extreme  = shift;
    my $tree_key = shift;

    my $trees = $extreme->stp_trees() || {};
    my $tree  = defined $tree_key ? $trees->{$tree_key} : undef;
    unless ($tree) {
        my $key = defined $tree_key ? $tree_key : 'undef';
        $extreme->error_throw(
            "SNMP::Info::Layer3::Extreme::stp_tree_ports() has no tree"
                . " '$key'. Pass a key from stp_trees(), read in the default"
                . " context.\n" );
        return;
    }

    my $states   = $extreme->stp_p_state()  || {};
    my $enable   = $extreme->stp_p_enable() || {};
    my $d_bridge = $extreme->stp_p_bridge() || {};
    my $d_port   = $extreme->stp_p_port()   || {};

    my %tree_ports;
    foreach my $idx ( keys %$states ) {
        my ( $inst, $ifindex ) = _ex_stpport_index($idx);
        next unless $inst eq $tree->{id};
        $tree_ports{$ifindex} = {
            tree_type         => $tree->{type},
            tree_id           => $tree->{id},
            state             => $states->{$idx},
            role              => undef,
            role_raw          => undef,
            enabled           =>
                scalar SNMP::Info::Bridge::_stp_enabled( $enable->{$idx} ),
            designated_bridge =>
                scalar SNMP::Info::Bridge::_stp_decode_bridge_id(
                $d_bridge->{$idx} ),
            designated_port => scalar SNMP::Info::Bridge::_stp_decode_port_id(
                $d_port->{$idx} ),
        };
    }
    return \%tree_ports;
}

sub stp_trees_complete {
    my $extreme = shift;

    my $trees = $extreme->stp_trees() || {};
    return 0 if $extreme->_stp_walk_incomplete('ex_stp_i_name');
    return keys %$trees ? 1 : 0;
}

# extremeStpVlanPortTable is indexed <vlan ifIndex>.<domain instance>
sub stp_vlan_map {
    my $extreme = shift;

    my $rows     = $extreme->ex_stp_vlan_mask() || {};
    my $vlan_ids = $extreme->ex_vlan_id()       || {};

    my %map;
    foreach my $idx ( keys %$rows ) {
        my ( $vlan_if, $inst ) = split /\./, $idx;
        my $vlan = $vlan_ids->{$vlan_if};
        next unless defined $vlan;
        $map{$vlan} = "domain.$inst";
    }
    return unless keys %map;
    return \%map;
}

# EXOS serves mplsL3VpnConfiguredVrfs 0 and no VRF row while VRs and VRFs
# are configured: they answer only as SNMPv3 contexts, so a zero from that
# MIB is no evidence of none
sub vrf_instances_complete {
    my $extreme = shift;

    my $complete = $extreme->SUPER::vrf_instances_complete(@_);
    return $complete unless $complete and ( $extreme->os() || '' ) eq 'xos';
    return;
}

sub _exos_vrf_context { return ( $_[0]->os() || '' ) eq 'xos' ? 1 : 0; }

# Each EXOS virtual router is an SNMPv3 context named like it; there is no
# v2c form.
sub _context_kinds {
    my ( $extreme, $feature ) = @_;

    return
        unless ( $feature // '' ) eq 'vrf' and $extreme->_exos_vrf_context();
    return ['vrf'];
}

sub _snmp_context {
    my ( $extreme, $kind, $id ) = @_;

    return unless ( $kind // '' ) eq 'vrf' and $extreme->_exos_vrf_context();
    return if !defined $id or $id eq q() or $id eq 'default';
    return { kind => 'vrf', id => $id, v2c => undef, v3 => $id };
}

# Each virtual router reads in its own context, named for it. EXOS serves
# the same address table in every context and scopes only routes and
# neighbors, so the ports of a context are those its routes use.
sub _vrf_context_filters           { return $_[0]->_exos_vrf_context(); }
sub _vrf_context_is_instance_name  { return $_[0]->_exos_vrf_context(); }
sub _vrf_context_ports_from_routes { return $_[0]->_exos_vrf_context(); }
sub _vrf_subnets_from_routes       { return $_[0]->_exos_vrf_context(); }

# EXOS puts a VLAN's IPv4 routes on its router interface, ifName
# "<vlan> rtif(<address>)", and the VLAN's addresses on the interface named
# "<vlan>", so a router interface adds its VLAN's. EXOS forbids two VLANs of
# one name. ifName decides membership, so it counts toward the read.
sub _vrf_route_ports {
    my ( $extreme, $name ) = @_;

    my $ports = $extreme->SUPER::_vrf_route_ports($name);
    return $ports unless $extreme->_exos_vrf_context();

    my $if_names = $extreme->_vrf_column( 'orig_i_name', $name, 'i_name' );
    my %port_named
        = map { $if_names->{$_} => $_ } sort { $a <=> $b } keys %$if_names;
    foreach my $port ( keys %$ports ) {
        my ($vlan) = ( $if_names->{$port} // q{} ) =~ /^(.+) rtif\(/
            or next;
        $ports->{ $port_named{$vlan} } = $name if exists $port_named{$vlan};
    }
    return $ports;
}

1;

__END__

=head1 NAME

SNMP::Info::Layer3::Extreme - Perl5 Interface to Extreme Network Devices

=head1 AUTHOR

Eric Miller, Bill Fenner

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $extreme = new SNMP::Info(
                          AutoSpecify => 1,
                          Debug       => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class      = $extreme->class();

 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Provides abstraction to the configuration information obtainable from an
Extreme device through SNMP.

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=item SNMP::Info::MAU

=item SNMP::Info::EDP

=back

=head2 Required MIBs

=over

=item F<EXTREME-BASE-MIB>

=item F<EXTREME-SYSTEM-MIB>

=item F<EXTREME-FDB-MIB>

=item F<EXTREME-VLAN-MIB>

=item F<EXTREME-POE-MIB>

=item F<EXTREME-STP-EXTENSIONS-MIB>

=item F<EXTREME-PORT-MIB>

=item F<EXTREME-MLAG-MIB>

=item Inherited Classes' MIBs

See classes listed above for their required MIBs.

=back

=head1 GLOBALS

These are methods that return scalar value from SNMP

=over

=item $extreme->model()

Returns model type.  Checks $extreme->id() against the F<EXTREME-BASE-MIB>.

=item $extreme->vendor()

Returns C<extreme>

=item $extreme->os()

Returns C<xos> or C<extremeware> depending on description()

=item $extreme->os_ver()

Parses device operating system version from description()

=item $extreme->serial()

Returns serial number

(C<extremeSystemID>)

=item $extreme->temp()

Returns system temperature

(C<extremeCurrentTemperature>)

=item $extreme->ps1_status()

Returns status of power supply 1

(C<extremePowerSupplyStatus.1>)

=item $extreme->ps2_status()

Returns status of power supply 2

(C<extremePowerSupplyStatus.2>)

=item $extreme->fan()

Returns fan status

(C<extremeFanOperational.1>)

=item $extreme->mac()

Returns base mac

(C<dot1dBaseBridgeAddress>)

=item $extreme->hasMSTP()

Returns 1 when the device runs MSTP: C<dot1dStpVersion> is 3.

=item $extreme->hasRSTP()

Returns 1 when the device runs 802.1W: C<dot1dStpVersion> is 2.

=item $extreme->hasPVST()

Returns 1 when any domain's ports run in PVST+ mode
(C<extremeStpPortPortMode> C<pvstp>).

=item $extreme->hasSTP()

Returns 1 when C<dot1dStpVersion> is 0 and a domain has no port in PVST+
mode.  A device with one such domain and one PVST+ domain answers 1 to
both C<hasSTP()> and C<hasPVST()>.

=back

=head2 Globals imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::MAU

See documentation in L<SNMP::Info::MAU/"GLOBALS"> for details.

=head2 Globals imported from SNMP::Info::EDP

See documentation in L<SNMP::Info::EDP/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Overrides

=over

=item $extreme->interfaces()

Returns a mapping between the Interface Table Index (iid) and the physical
port name.

=item $extreme->i_duplex()

Parses mau_index and mau_link to return the duplex information for
interfaces.

=item $extreme->i_duplex_admin()

Parses C<mac_index>,C<mau_autostat>,C<mau_type_admin> in
order to find the admin duplex setting for all the interfaces.

Returns either (auto,full,half).

=item $extreme->i_ignore()

Returns reference to hash.  Increments value of IID if port is to be ignored.

Ignores VLAN meta interfaces and loopback

=item $extreme->fw_mac()

Returns reference to hash of forwarding table MAC addresses.

C<fw_mac()>, C<fw_port()>, C<fw_status()> and C<qb_fw_vlan()> read the first
of these with entries, and share its keys: C<dot1qTpFdbTable>,
C<extremeFdbMacExosFdbTable>, C<dot1dTpFdbTable>, C<extremeFdbMacFdbTable>.
ExtremeXOS answers from C<extremeFdbMacExosFdbTable>, which lists a MAC once
for each VLAN it is in.  The last two give no VLAN.

(C<extremeFdbMacExosFdbMacAddress>, C<extremeFdbMacFdbMacAddress>)

=item $extreme->fw_port()

Returns reference to hash of forwarding table entries mapped to bridge
ports.  Entries of C<extremeFdbMacExosFdbTable> with no learned port are left
out.

(C<extremeFdbMacExosFdbPortIfIndex>, C<extremeFdbMacFdbPortIfIndex>)

=item $extreme->fw_status()

Returns reference to hash of forwarding table entry status.

(C<extremeFdbMacExosFdbStatus>, C<extremeFdbMacFdbStatus>)

=item $extreme->qb_fw_vlan()

Returns reference to hash of forwarding table entry VLAN IDs, keyed like
C<fw_mac()>.  An entry of C<extremeFdbMacExosFdbTable> whose VLAN has no ID in
C<extremeVlanIfVlanId> is left out.

(C<extremeFdbMacExosFdbVlanIfIndex>)

=item $extreme->lldp_if()

Returns the mapping to the SNMP Interface Table. Extreme LLDP uses the
bridge index rather than ifIndex.

=item $extreme->i_stp_state()

Returns reference to hash.  Key: C<ifIndex>, Value: the port state in the
device's default spanning tree, from C<dot1dStpPortState> mapped through
C<bp_index>.  Returns an empty hash when the device serves no
C<BRIDGE-MIB> STP port table; the vendor C<extremeStpPortTable> is not
used, since it is keyed by STP domain.

(C<dot1dStpPortState>)

=item $extreme->i_vlan()

Returns a mapping between C<ifIndex> and the VLAN.

=item $extreme->i_pvid()

Returns a mapping between C<ifIndex> and the PVID, as set by set_i_pvid().

=item $extreme->i_vlan_membership()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of VLAN
IDs.  These are the VLANs which are members of the egress list for the port.

  Example:
  my $interfaces = $extreme->interfaces();
  my $vlans      = $extreme->i_vlan_membership();

  foreach my $iid (sort keys %$interfaces) {
    my $port = $interfaces->{$iid};
    my $vlan = join(',', sort(@{$vlans->{$iid}}));
    print "Port: $port VLAN: $vlan\n";
  }

=item $extreme->i_vlan_membership_untagged()

Returns reference to hash of arrays: key = C<ifIndex>, value = array of VLAN
IDs.  These are the VLANs which are members of the untagged egress list for
the port.

=item $extreme->v_index()

Returns VLAN IDs from C<extremeVlanIfTable>, or from C<Q-BRIDGE-MIB> when
that table is empty.

=item $extreme->v_name()

Returns VLAN names from C<extremeVlanIfDescr>, or C<dot1qVlanStaticName>
when C<extremeVlanIfTable> is empty.

(C<extremeVlanIfDescr>)

=item $extreme->bp_index()

Returns reference to hash of bridge port table entries map back to interface
identifier (iid)

Returns (C<ifIndex>) for both key and value since we're using
F<EXTREME-FDB-MIB> rather than F<BRIDGE-MIB>.

=item $extreme->vrf_instances_complete( [ \@names ] )

On ExtremeXOS, returns undef where L<SNMP::Info::VRF> would return 1.
EXOS serves C<mplsL3VpnConfiguredVrfs> as 0 even with virtual routers
configured, since they answer only as SNMPv3 contexts. So the list is
never known to be whole. A caller name still returns 0.

=item $extreme->context_kinds($feature)

Returns C<['vrf']> for C<vrf> on ExtremeXOS, where each virtual router
answers in its own SNMPv3 context.
Returns nothing otherwise, and nothing on ExtremeWare. See
C<context_kinds()> in L<SNMP::Info>.

=item $extreme->snmp_context($kind, $id)

Returns nothing for kinds other than C<vrf>. See
C<snmp_context()> in L<SNMP::Info>.

On ExtremeXOS, for a virtual router name returns C<< { kind =E<gt>
'vrf', id =E<gt> $name, v2c =E<gt> undef, v3 =E<gt> $name } >>. The
default virtual router is the default context, so C<default> and an
empty name get nothing.

On ExtremeXOS C<v2c> is undef. The ExtremeXOS user guide documents an
SNMPv2c read community of the form C<vr_name@community_name> for a user
virtual router. That form is unverified, so it is not offered as C<v2c>.
If you can confirm it on a device, please open an issue with a walk.
SNMPv3 with the virtual router name as the context is verified; use it.

=item $extreme->peth_port_power()

Power supplied by PoE ports, in milliwatts

(C<extremePethPortMeasuredPower>)

=item $extreme->peth_power_watts()

The configured maximum amount of in-line power available to the slot.

(C<extremePethSlotPowerLimit>)

=back

=head2 VRF Instances

See L<SNMP::Info::VRF/"VRF Instances"> for the readers. ExtremeXOS uses
context mode.

=head3 ExtremeXOS

=over

=item *

On ExtremeXOS 33.6 the virtual routers answer only as SNMPv3 contexts,
and the device serves no list of them: C<mplsL3VpnConfiguredVrfs> is 0
and C<MPLS-L3VPN-STD-MIB> has no row. Pass the names with
C<vrf_instances(\@names)>. Each reads in the context of its name.

=item *

The address table is the same in every context. So the ports of a
context are the interfaces of its C<inetCidrRouteTable> routes, and its
addresses, neighbors and subnets are those on them.

=item *

EXOS puts a VLAN's IPv4 routes on its router interface, whose C<ifName>
is C<< <vlan> rtif(<address>) >>, and the VLAN's addresses on the
interface named C<< <vlan> >>. A router interface therefore also makes
its VLAN's interface a port of the context.

=item *

The default context works the same way, for the default virtual router.

=item *

A subnet two virtual routers share is read from each one's connected
route.

=item *

A name the device lacks has no route, so it reads no port, address or
neighbor.

=back

=head2 Spanning Tree Instance Globals

=over

=item $extreme->stp_i_mac()

Returns the MAC extracted from (C<extremeStpDomainBridgeId>).

=item $extreme->stp_i_id()

Returns the unique identifier of the STP domain.

(C<extremeStpDomainStpdInstance>)

=item $extreme->stp_i_time()

Returns time since last topology change detected. (100ths/second)

(C<extremeStpDomainTimeSinceTopologyChange>)

=item $extreme->stp_i_time()

Returns time since last topology change detected. (100ths/second)

(C<extremeStpDomainTimeSinceTopologyChange>)

=item $extreme->stp_i_time()

Returns the total number of topology changes detected.

(C<extremeStpDomainTopChanges>)

=item $extreme->stp_i_root()

Returns root of STP.

(C<extremeStpDomainDesignatedRoot>)

=item $extreme->stp_i_root_port()

Returns the port number of the port that offers the lowest cost path
to the root bridge.

(C<extremeStpDomainRootPortIfIndex>)

=item $extreme->stp_i_priority()

Returns the port number of the port that offers the lowest cost path
to the root bridge.

(C<extremeStpDomainBridgePriority>)

=back

=head2 Spanning Tree Protocol Port Table

=over

=item $extreme->stp_p_id()

(C<extremeStpPortPortIfIndex>)

=item $extreme->stp_p_stg_id()

(C<extremeStpDomainStpdInstance>)

=item $extreme->stp_p_priority()

(C<extremeStpPortPortPriority>)

=item $extreme->stp_p_state()

(C<extremeStpPortPortState>)

=item $extreme->stp_p_enable()

(C<extremeStpPortStpEnabled>)

=item $extreme->stp_p_cost()

(C<extremeStpPortPathCost>)

=item $extreme->stp_p_root()

(C<extremeStpPortDesignatedRoot>)

=item $extreme->stp_p_bridge()

(C<extremeStpPortDesignatedBridge>)

=item $extreme->stp_p_port()

(C<extremeStpPortDesignatedPort>)

=back

=head2 Spanning Tree Trees

EXOS runs one spanning tree per STP domain, served in the default
context.  These override L<SNMP::Info::Bridge/"Spanning Tree Trees">,
where the records are described.

The tree records:

=over

=item Keys

C<domain.N> for each domain, N its C<extremeStpDomainStpdInstance>.

=item C<name>

The domain name, C<extremeStpDomainStpdName>.

=item C<vlan>

The domain's carrier VLAN, C<extremeStpDomainStpdTag>, when it is not
0.

=item C<protocol>

C<dot1dStpVersion> is device-wide, so a domain's protocol is:

=over

=item *

C<pvst> when a port of the domain runs in PVST+ mode
(C<extremeStpPortPortMode> C<pvstp>);

=item *

else C<stp> when C<dot1dStpVersion> is 0;

=item *

else the protocol C<dot1dStpVersion> names, when the device has one
domain;

=item *

else undef.

=back

=item C<measured>

1 on EXOS, 0 otherwise.

=item C<ports_complete>

1.

=item C<contexts>

The default context.

=item C<bridge>, C<root>

C<extremeStpDomainBridgeId> and C<extremeStpDomainDesignatedRoot>.

=back

The port records come from C<extremeStpPortTable>: C<state>
(C<extremeStpPortPortState>), C<enabled> (C<extremeStpPortStpEnabled>),
C<designated_bridge> and C<designated_port>.  C<role> and C<role_raw>
are undef: the MIB serves none.

=over

=item $extreme->stp_protocols()

Returns reference to an array of the protocols C<hasSTP()>, C<hasRSTP()>,
C<hasMSTP()> and C<hasPVST()> report, or nothing.

=item $extreme->stp_trees()

Returns reference to hash of domain records keyed
C<domain.E<lt>instanceE<gt>>.

=item $extreme->stp_tree_ports($tree_key)

Returns reference to hash of the domain's port records keyed by ifIndex,
from (C<extremeStpPortTable>).

=item $extreme->stp_trees_complete()

Returns 1 or 0, as L<SNMP::Info::Bridge/"Spanning Tree Trees">
describes.  0 when the device serves no domain, or the
C<extremeStpDomainStpdName> walk was incomplete.

=item $extreme->stp_vlan_map()

Returns reference to hash mapping VLAN id to domain key, from the index of
(C<extremeStpVlanPortTable>) and (C<extremeVlanIfVlanId>).

=item $extreme->ex_stp_i_name()

(C<extremeStpDomainStpdName>)

=item $extreme->ex_stp_i_tag()

(C<extremeStpDomainStpdTag>)

=item $extreme->ex_stp_p_mode()

(C<extremeStpPortPortMode>)

=item $extreme->ex_stp_vlan_mask()

(C<extremeStpVlanPortPortMask>)

=back

=head2 Link Aggregation

=over

=item $extreme->agg_ports()

Returns a reference to a hash mapping each member port ifIndex to the
ifIndex of its load sharing master, from C<extremePortLoadshare2Table>.
The master is a port of the group, so it maps to itself, and so does the
only port of a one-port group. Returns an empty hash when the device serves
no load sharing rows.

=item $extreme->lag_groups()

As described in L<SNMP::Info::IEEE802dot3ad/"METHODS">, keyed by the load
sharing master port, with:

=over

=item *

The master port is a member of its own aggregate.

=item *

An aggregate whose master or member is an MLAG port
(C<extremeMlagPortTable>) gets C<mc>: C<kind> C<mlag>, C<group> the MLAG
port id (C<extremeMlagPortId>), C<domain> the peer name
(C<extremeMlagPortPeer>), and C<state> the local link status
(C<extremeMlagPortLocalLinkStatus>).

=item *

A load sharing group with one port is an aggregate with that port as its
only member.

=item *

An MLAG port with no load sharing row is an aggregate of its own, keyed
by the port, with the port as its member.

=back

=item $extreme->mlag_domains()

As described in L<SNMP::Info::IEEE802dot3ad/"METHODS">, keyed by MLAG
peer name (C<extremeMlagPeerTable>), with C<kind> C<mlag> and these
fields:

=over

=item *

C<system_mac>: the operational LACP MAC, C<extremeMlagPeerOperLacpMac>.

=item *

C<peer>: the peer address, C<extremeMlagPeerIP>, served as an address or
as text.

=item *

C<status>: the checkpoint status, C<extremeMlagPeerCheckPointStatus>.

=back

=item $extreme->ex_loadshare()

(C<extremePortLoadshare2Status>)

=item $extreme->ex_mlag_peer_ip()

(C<extremeMlagPeerIP>)

=item $extreme->ex_mlag_peer_status()

(C<extremeMlagPeerCheckPointStatus>)

=item $extreme->ex_mlag_peer_lacp_mac()

(C<extremeMlagPeerOperLacpMac>)

=item $extreme->ex_mlag_port_id()

(C<extremeMlagPortId>)

=item $extreme->ex_mlag_port_peer()

(C<extremeMlagPortPeer>)

=item $extreme->ex_mlag_port_state()

(C<extremeMlagPortLocalLinkStatus>)

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::MAU

See documentation in L<SNMP::Info::MAU/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::EDP

See documentation in L<SNMP::Info::EDP/"TABLE METHODS"> for details.

=head1 SET METHODS

These are methods that provide SNMP set functionality for overridden methods
or provide a simpler interface to complex set operations.  See
L<SNMP::Info/"SETTING DATA VIA SNMP"> for general information on set
operations.

ExtremeWare is configured through C<ifStackTable> and
C<extremeVlanEncapsIfTable>. ExtremeXOS has neither table, so when
C<extremeVlanEncapsIfTable> is empty these methods use C<dot1qPvid> and
C<dot1qVlanStaticEgressPorts> from C<Q-BRIDGE-MIB> instead.

=over

=item $extreme->set_i_vlan ( vlan, ifIndex )

Changes an access (untagged) port VLAN, must be supplied with the numeric
VLAN ID and port C<ifIndex>.  This method should only be used on end station
(non-trunk) ports.  Through C<Q-BRIDGE-MIB>, a VLAN already tagged on the
port is removed from its egress list first.

  Example:
  my %if_map = reverse %{$extreme->interfaces()};
  $extreme->set_i_vlan('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't change port VLAN. ",$extreme->error(1);

=item $extreme->set_i_pvid ( pvid, ifIndex )

Sets port default VLAN, must be supplied with the numeric VLAN ID and
port C<ifIndex>.  This method should only be used on trunk ports.  Through
C<Q-BRIDGE-MIB>, a VLAN tagged on the port is refused; use C<set_i_vlan>.

  Example:
  my %if_map = reverse %{$extreme->interfaces()};
  $extreme->set_i_pvid('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't change port default VLAN. ",$extreme->error(1);

=item $extreme->set_add_i_vlan_tagged ( vlan, ifIndex )

Adds the VLAN to the enabled VLANs list of the port, must be supplied with the
numeric VLAN ID and port C<ifIndex>.

  Example:
  my %if_map = reverse %{$extreme->interfaces()};
  $extreme->set_add_i_vlan_tagged('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't add port to egress list. ",$extreme->error(1);

=item $extreme->set_remove_i_vlan_tagged ( vlan, ifIndex )

Removes the VLAN from the enabled VLANs list of the port, must be supplied
with the numeric VLAN ID and port C<ifIndex>.

  Example:
  my %if_map = reverse %{$extreme->interfaces()};
  $extreme->set_remove_i_vlan_tagged('2', $if_map{'FastEthernet0/1'})
    or die "Couldn't add port to egress list. ",$extreme->error(1);

=back

=head1 Data Munging Callback Subroutines

=over

=item $extreme->munge_power_stat()

Removes 'present' and changes 'not' to 'Not' in the front of a string.

=item $extreme->munge_true_ok()

Replaces 'true' with "OK" and 'false' with "Not OK".

=back

=cut
