# SNMP::Info::LLDP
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

package SNMP::Info::LLDP;

use strict;
use warnings;
use Exporter;
use SNMP::Info;

@SNMP::Info::LLDP::ISA       = qw/SNMP::Info Exporter/;
@SNMP::Info::LLDP::EXPORT_OK = qw//;

our ($VERSION, %FUNCS, %GLOBALS, %MIBS, %MUNGE);

$VERSION = '3.986002';

%MIBS = (
    'LLDP-MIB'          => 'lldpLocSysCapEnabled',
    'LLDP-EXT-MED-MIB'  => 'lldpXMedMIB',
    'LLDP-EXT-DOT1-MIB' => 'lldpXdot1MIB',
    'LLDP-EXT-DOT3-MIB' => 'lldpXdot3MIB',
    'LLDP-V2-MIB'       => 'lldpV2LocSysCapEnabled',
);

%GLOBALS = (
    'lldp_sysname' => 'lldpLocSysName',
    'lldp_sysdesc' => 'lldpLocSysDesc',
    'lldp_sys_cap' => 'lldpLocSysCapEnabled',
    'lldp_loc_id_type'  => 'lldpLocChassisIdSubtype',
    'lldp_loc_id_os'    => 'lldpLocChassisId',
    'lldp_v2_sys_cap'   => 'lldpV2LocSysCapEnabled',
);

%FUNCS = (
    # LLDP-MIB::lldpLocManAddrTable
    'lldp_lman_addr' => 'lldpLocManAddrIfId',

    # LLDP-MIB::LldpLocPortEntry
    'lldp_lport_id'   => 'lldpLocPortId',
    'lldp_lport_desc' => 'lldpLocPortDesc',

    # LLDP-MIB::lldpRemTable
    'lldp_rem_id_type'  => 'lldpRemChassisIdSubtype',
    'lldp_rem_id'       => 'lldpRemChassisId',
    'lldp_rem_pid_type' => 'lldpRemPortIdSubtype',
    'lldp_rem_pid'      => 'lldpRemPortId',
    'lldp_rem_desc'     => 'lldpRemPortDesc',
    'lldp_rem_sysname'  => 'lldpRemSysName',
    'lldp_rem_sysdesc'  => 'lldpRemSysDesc',
    'lldp_rem_sys_cap'  => 'lldpRemSysCapEnabled',
    'lldp_rem_cap_spt'  => 'lldpRemSysCapSupported',

    # LLDP-MIB::lldpXMedRemInventoryTable
    'lldp_rem_hw_rev' => 'lldpXMedRemHardwareRev',
    'lldp_rem_fw_rev' => 'lldpXMedRemFirmwareRev',
    'lldp_rem_sw_rev' => 'lldpXMedRemSoftwareRev',
    'lldp_rem_serial' => 'lldpXMedRemSerialNum',
    'lldp_rem_vendor' => 'lldpXMedRemMfgName',
    'lldp_rem_model'  => 'lldpXMedRemModelName',
    'lldp_rem_asset'  => 'lldpXMedRemAssetID',

    'lldp_rem_media_cap'     => 'lldpXMedRemCapCurrent',
    'lldp_rem_media_cap_spt' => 'lldpXMedRemCapSupported',

    # LLDP-MIB::lldpRemManAddrTable
    'lldp_rman_addr' => 'lldpRemManAddrIfSubtype',

    # LLDP-V2-MIB::lldpV2RemTable
    'lldp_v2_rem_id_type'  => 'lldpV2RemChassisIdSubtype',
    'lldp_v2_rem_id'       => 'lldpV2RemChassisId',
    'lldp_v2_rem_pid_type' => 'lldpV2RemPortIdSubtype',
    'lldp_v2_rem_pid'      => 'lldpV2RemPortId',
    'lldp_v2_rem_desc'     => 'lldpV2RemPortDesc',
    'lldp_v2_rem_sysname'  => 'lldpV2RemSysName',
    'lldp_v2_rem_sysdesc'  => 'lldpV2RemSysDesc',
    'lldp_v2_rem_sys_cap'  => 'lldpV2RemSysCapEnabled',
    'lldp_v2_rem_cap_spt'  => 'lldpV2RemSysCapSupported',

    # LLDP-V2-MIB::lldpV2RemManAddrTable
    'lldp_v2_rman_addr' => 'lldpV2RemManAddrIfSubtype',

    # LLDP-V2-MIB::lldpV2DestAddressTable
    'lldp_v2_dest_mac' => 'lldpV2DestMacAddress',
);

%MUNGE = (
    'lldp_sysdesc'       => \&SNMP::Info::munge_null,
    'lldp_sysname'       => \&SNMP::Info::munge_null,
    'lldp_rem_sysname'   => \&SNMP::Info::munge_null,
    'lldp_rem_sysdesc'   => \&SNMP::Info::munge_null,
    'lldp_rem_desc'      => \&SNMP::Info::munge_null,
    'lldp_lport_id'      => \&SNMP::Info::munge_null,
    'lldp_lport_desc'    => \&SNMP::Info::munge_null,
    'lldp_sys_cap'       => \&SNMP::Info::munge_bits,
    'lldp_rem_sys_cap'   => \&SNMP::Info::munge_bits,
    'lldp_rem_cap_spt'   => \&SNMP::Info::munge_bits,

    'lldp_rem_hw_rev' => \&SNMP::Info::munge_null,
    'lldp_rem_fw_rev' => \&SNMP::Info::munge_null,
    'lldp_rem_sw_rev' => \&SNMP::Info::munge_null,
    'lldp_rem_serial' => \&SNMP::Info::munge_null,
    'lldp_rem_vendor' => \&SNMP::Info::munge_null,
    'lldp_rem_model'  => \&SNMP::Info::munge_null,
    'lldp_rem_asset'  => \&SNMP::Info::munge_null,

    'lldp_rem_media_cap'     => \&SNMP::Info::munge_bits,
    'lldp_rem_media_cap_spt' => \&SNMP::Info::munge_bits,

    'lldp_v2_sys_cap'     => \&SNMP::Info::munge_bits,
    'lldp_v2_rem_desc'    => \&SNMP::Info::munge_null,
    'lldp_v2_rem_sysname' => \&SNMP::Info::munge_null,
    'lldp_v2_rem_sysdesc' => \&SNMP::Info::munge_null,
    'lldp_v2_rem_sys_cap' => \&SNMP::Info::munge_bits,
    'lldp_v2_rem_cap_spt' => \&SNMP::Info::munge_bits,
    'lldp_v2_dest_mac'    => \&SNMP::Info::munge_mac,
);

sub hasLLDP {
    my $lldp = shift;

    # We may be have LLDP, but nothing in lldpRemoteSystemsData Tables
    # so we could be running LLDP but not return any useful information
    my $lldp_cap = $lldp->lldp_sys_cap();
    return 1 if defined $lldp_cap;
    return 1 if defined $lldp->lldp_v2_sys_cap();

    # If the device doesn't return local system capabilities, fallback
    # by checking if it would report neighbors
    return 1 if defined $lldp->_lldp_source();

    return;
}

# Neighbors come from one MIB per device: devices serving both report each
# neighbor in both. LLDP-MIB local data may sit beside LLDP-V2-MIB neighbors,
# so the remote tables decide. No neighbors is remembered as '' so empty
# walks are not repeated on every call; clear_cache resets it.
sub _lldp_source {
    my $lldp = shift;

    return $lldp->{_lldp_source} || undef if exists $lldp->{_lldp_source};

    my $source;
    if ( scalar keys %{ $lldp->lldp_rem_id() || {} } ) {
        $source = 'v1';
    }
    elsif ( scalar keys %{ $lldp->lldp_v2_rem_id() || {} } ) {
        $source = 'v2';
    }
    $lldp->{_lldp_source} = $source // '';
    return $source;
}

# Index of the nearest-bridge agent in lldpV2DestAddressTable
sub _lldp_v2_agent {
    my $lldp = shift;

    return $lldp->{_lldp_v2_agent} || undef if exists $lldp->{_lldp_v2_agent};

    my $agent;
    my $dest = $lldp->lldp_v2_dest_mac() || {};
    foreach my $idx ( keys %$dest ) {
        my $mac = $dest->{$idx} || '';
        $agent = $idx if lc $mac eq '01:80:c2:00:00:0e';
    }
    $lldp->{_lldp_v2_agent} = $agent // '';
    return $agent;
}

# Remote column from the chosen MIB, named by its LLDP-MIB method. LLDP-V2-MIB
# rows may repeat a neighbor once per agent, so keep the nearest-bridge agent.
sub _lldp_rem {
    my ( $lldp, $method, $partial ) = @_;

    my $source = $lldp->_lldp_source() || '';
    return $lldp->$method($partial) || {} unless $source eq 'v2';

    ( my $v2_method = $method ) =~ s/^lldp_/lldp_v2_/;
    my $rows  = $lldp->$v2_method($partial) || {};
    my $agent = $lldp->_lldp_v2_agent();
    return $rows unless defined $agent;

    return { map { $_ => $rows->{$_} }
            grep { ( ( split /\./, $_ )[2] // '' ) eq $agent } keys %$rows };
}

sub lldp_if {
    my $lldp    = shift;
    my $partial = shift;

    my $addr = $lldp->_lldp_rem( 'lldp_rem_pid', $partial );
    return { map { $_ => ( split /\./, $_ )[1] } keys %$addr }
        if ( $lldp->_lldp_source() || '' ) eq 'v2';

    my $r_i_descr = _lldp_reverse_all( $lldp->i_description() );
    my $r_i_alias = _lldp_reverse_all( $lldp->i_alias() );

    my %lldp_if;
    my %port_id_lookup;
    foreach my $key ( keys %$addr ) {
        my @aOID = split( '\.', $key );
        my $port = $aOID[1];
        next unless $port;

        # Local LLDP port may not equate to ifIndex, see LldpPortNumber
        # TEXTUAL-CONVENTION in LLDP-MIB. Cross reference lldpLocPortDesc
        # with ifDescr and ifAlias to get ifIndex, prefer ifDescr over
        # ifAlias because using cross ref with description is correct
        # behavior according to the LLDP-MIB. Some devices (eg H3C gear)
        # seem to use ifAlias though.
        # snmp::info #372 -> to make things even more complex some devices
        # have different behaviour depending on os version (nx-os 6 vs 7)
        # so we made this a function to allow overrides in more specific
        # modules
        my $lldp_desc = $lldp->lldp_lport_desc($port);
        my $desc      = $lldp_desc->{$port};

        # If cross reference is successful use it, otherwise stick with
        # lldpRemLocalPortNum
        $lldp_if{$key} = _lldp_desc_if( $desc, $r_i_descr )
            // _lldp_desc_if( $desc, $r_i_alias )
            // $lldp->_lldp_lport_id_if( $port, $r_i_descr, \%port_id_lookup )
            // $port;
    }
    return \%lldp_if;
}

# Value => [ every key holding it ], so a value two interfaces share is seen
sub _lldp_reverse_all {
    my $table = shift || {};

    my %reverse;
    push @{ $reverse{ $table->{$_} } }, $_ for keys %$table;
    return \%reverse;
}

# A description several interfaces share (Junos gives both members of a
# link the same ifAlias) names none of them
sub _lldp_desc_if {
    my ( $desc, $r_table ) = @_;

    return unless defined $desc and length $desc;
    my $ifindexes = $r_table->{$desc} or return;
    return unless @$ifindexes == 1;
    return $ifindexes->[0];
}

# Some agents (Dell OS10) serve no lldpLocPortDesc, only lldpLocPortId
# holding the interface name, and number ports neither by ifIndex nor by
# bridge port. ifName is read by its MIB name because Layer3 i_name returns
# ifAlias. Both columns are walked whole, once, and only when a port needs
# them: one bulk walk costs fewer requests than a fetch per neighbor.
sub _lldp_lport_id_if {
    my ( $lldp, $port, $r_i_descr, $lookup ) = @_;

    $lookup->{port_id} //= $lldp->lldp_lport_id() || {};
    my $id = $lookup->{port_id}{$port};
    return unless defined $id and length $id;

    $lookup->{if_name} //= { reverse %{ $lldp->ifName() || {} } };
    return $lookup->{if_name}{$id} // _lldp_desc_if( $id, $r_i_descr );
}

# One management address of a family per neighbor. A neighbor can announce
# several: take the first usable one in sorted order, so that every read
# gives the same one. An unusable address is kept when there is no other.
sub _lldp_one_addr {
    my ( $lldp, $family, $unusable, $partial ) = @_;

    my $rman_addr = $lldp->_lldp_rem( 'lldp_rman_addr', $partial );

    my %address;
    foreach my $key ( sort keys %$rman_addr ) {
        my ( $index, $proto, $addr ) = $lldp->_lldp_addr_index($key);
        next unless defined $index and $proto == $family;
        next
            if defined $address{$index}
            and ( $address{$index} !~ $unusable or $addr =~ $unusable );
        $address{$index} = $addr;
    }
    return \%address;
}

sub lldp_ip {
    my $lldp    = shift;
    my $partial = shift;

    # 0.0.0.0, loopback and link-local
    my $unusable = qr/^(?:0[.]0[.]0[.]0$|127[.]|169[.]254[.])/;
    my %lldp_ip  = %{ $lldp->_lldp_one_addr( 1, $unusable, $partial ) };

    # Neighbors often advertise only a MAC chassis ID. Return 0.0.0.0 for
    # them, which callers resolve by looking up c_id among known devices.
    my $id_types = $lldp->_lldp_rem( 'lldp_rem_id_type', $partial );
    foreach my $key ( keys %$id_types ) {
        next if defined $lldp_ip{$key};
        $lldp_ip{$key} = '0.0.0.0'
            if ( $id_types->{$key} // '' ) eq 'macAddress';
    }
    return \%lldp_ip;
}

sub lldp_ipv6 {
    my $lldp    = shift;
    my $partial = shift;

    # ::, ::1 and link-local
    my $unusable = qr/^(?:(?:0000:){7}000[01]$|fe[89ab])/;
    return $lldp->_lldp_one_addr( 2, $unusable, $partial );
}

sub lldp_mac {
    my $lldp    = shift;
    my $partial = shift;

    return $lldp->_lldp_one_addr( 6, qr/^(?:00:){5}00$/, $partial );
}

sub lldp_addr {
    my $lldp    = shift;
    my $partial = shift;

    my $rman_addr = $lldp->_lldp_rem( 'lldp_rman_addr', $partial );

    my %lldp_ip;
    foreach my $key ( keys %$rman_addr ) {
        my ( $index, $proto, $addr ) = $lldp->_lldp_addr_index($key);
        next unless defined $index;
        $lldp_ip{$index} = $addr;
    }
    return \%lldp_ip;
}

sub lldp_addrs {
    my $lldp    = shift;
    my $partial = shift;

    my $rman_addr = $lldp->_lldp_rem( 'lldp_rman_addr', $partial );

    my %rows;
    foreach my $key ( keys %$rman_addr ) {
        my ( $index, $proto, $addr ) = $lldp->_lldp_addr_index($key);
        next unless defined $index;
        push @{ $rows{$index} }, [ $proto, $addr ];
    }

    my %lldp_addrs;
    foreach my $index ( keys %rows ) {
        $lldp_addrs{$index} = [
            map  { $_->[1] }
            sort { $a->[0] <=> $b->[0] or $a->[1] cmp $b->[1] }
                @{ $rows{$index} }
        ];
    }
    return \%lldp_addrs;
}

# For a class whose lldp_ip and lldp_ipv6 read another table than
# lldpRemManAddrTable: one address per family, from those methods.
# 0.0.0.0 is lldp_ip's stand-in for a neighbor with no address.
sub _lldp_addrs_from_families {
    my ( $lldp, $partial ) = @_;

    my %lldp_addrs;
    foreach my $method (qw/lldp_ip lldp_ipv6/) {
        my $addrs = $lldp->$method($partial) || {};
        foreach my $key ( keys %$addrs ) {
            my $addr = $addrs->{$key};
            next unless defined $addr and length $addr;
            next if $addr eq '0.0.0.0';
            push @{ $lldp_addrs{$key} }, $addr;
        }
    }
    return \%lldp_addrs;
}

sub lldp_port {
    my $lldp    = shift;
    my $partial = shift;

    my $pdesc = $lldp->_lldp_rem( 'lldp_rem_desc',     $partial );
    my $pid   = $lldp->_lldp_rem( 'lldp_rem_pid',      $partial );
    my $ptype = $lldp->_lldp_rem( 'lldp_rem_pid_type', $partial );
    my $desc  = $lldp->_lldp_rem( 'lldp_rem_sysdesc',  $partial );

    my %lldp_port;
    foreach my $key ( sort keys %$pid ) {
        my $port = $pdesc->{$key};
        my $type = $ptype->{$key};
        if (    $type
            and ( $type eq 'interfaceName' or $type eq 'local' )
            and ( defined $pid->{$key} and $pid->{$key} !~ /^\d+$/ ) )
        {

            # If the pid claims to be an interface name,
            # believe it.
            $port = SNMP::Info::munge_null( $pid->{$key} );
        }
        unless ($port) {
            $port = $pid->{$key};
            next unless $port;
            next unless $type;

          # May need to format other types in the future, i.e. Network address
            if ( $type =~ /mac/ ) {
                $port = SNMP::Info::munge_mac($port)
            }
            elsif ( $type ne 'networkAddress' ) {
                $port = SNMP::Info::munge_null($port);
            }
        }

        # Avaya/Nortel lldpRemPortDesc doesn't match ifDescr, but we can still
        # figure out slot.port based upon lldpRemPortDesc
        if ( defined $desc->{$key}
            && $desc->{$key}
            =~ /^Ethernet\s(?:Routing\s)?Switch\s\d|^Virtual\sServices\sPlatform\s\d/
            && $port =~ /^(Unit\s+(\d+)\s+)?Port\s+(\d+)$/ )
        {
            $port = defined $1 ? "$2.$3" : "1.$3";
        }

        $lldp_port{$key} = $port;
    }
    return \%lldp_port;
}

sub _lldp_id_string {
    my $lldp    = shift;
    my $id    = shift;
    my $type    = shift // '';

    # May need to format other types in the future
    if ( $type =~ /mac/ ) {
        # Some agents, such as SONiC and FortiSwitch, serve the MAC as text
        my $text = lc( $id // '' );
        $text = undef unless $text =~ /^(?:[0-9a-f]{2}:){5}[0-9a-f]{2}$/;
        $id   = SNMP::Info::munge_mac($id) // $text;
    } elsif ( $type eq 'networkAddress' ) {
        if ( length( unpack( 'H*', $id ) ) == 10 ) {

            # IP address - first octet is IANA Address Family Number, need
            # walk with IPv6
            my @octets
                = ( map { sprintf "%02x", $_ } unpack( 'C*', $id ) )
                [ 1 .. 4 ];
            $id = join '.', map { hex($_) } @octets;
        }
        elsif ( $id =~ /^\x02.{16}\z/s ) {
            $id = SNMP::Info::munge_inetaddress( substr $id, 1 );
        }
        else {
            $id = SNMP::Info::munge_null($id);
        }
    }
    else {
        $id = SNMP::Info::munge_null($id);
    }

    return $id;
}

sub lldp_id {
    my $lldp    = shift;
    my $partial = shift;

    my $ch_type = $lldp->_lldp_rem( 'lldp_rem_id_type', $partial );
    my $ch      = $lldp->_lldp_rem( 'lldp_rem_id',      $partial );

    my %lldp_id;
    foreach my $key ( keys %$ch ) {
        my $id = $ch->{$key};
        next unless $id;
        my $type = $ch_type->{$key};
        next unless $type;

        $id = $lldp->_lldp_id_string($id, $type);
        $lldp_id{$key} = $id;
    }
    return \%lldp_id;
}

sub lldp_loc_id {
    my $lldp    = shift;
    my $ch_type = $lldp->lldp_loc_id_type();
    my $ch      = $lldp->lldp_loc_id_os();
    return $lldp->_lldp_id_string($ch, $ch_type);
}

sub lldp_platform {
    my $lldp    = shift;
    my $partial = shift;

    my $rid  = $lldp->_lldp_rem( 'lldp_rem_id',      $partial );
    my $desc = $lldp->_lldp_rem( 'lldp_rem_sysdesc', $partial );
    my $name = $lldp->_lldp_rem( 'lldp_rem_sysname', $partial );

    my %lldp_platform;
    foreach my $key ( keys %$rid ) {
        $lldp_platform{$key} = $desc->{$key} || $name->{$key};
    }
    return \%lldp_platform;
}

sub lldp_cap {
    my $lldp    = shift;
    my $partial = shift;

    my $lldp_caps = $lldp->_lldp_rem( 'lldp_rem_cap_spt', $partial );

    # Encoded as BITS which Perl Net-SNMP implementation doesn't seem to
    # be able to enumerate for us, so we have to get it from the MIB
    # and enumerate ourselves
    my $cap_leaf
        = ( $lldp->_lldp_source() || '' ) eq 'v2'
        ? 'LLDP-V2-MIB::lldpV2RemSysCapEnabled'
        : 'LLDP-MIB::lldpRemSysCapEnabled';
    my $oid = SNMP::translateObj( $cap_leaf, 0, 1 ) || '';
    my $enums = (
        ( ref {} eq ref $SNMP::MIB{$oid}{'enums'} )
        ? $SNMP::MIB{$oid}{'enums'}
        : {}
    );
    my %r_enums = reverse %$enums;

    my %lldp_cap;
    foreach my $key ( keys %$lldp_caps ) {
        my $cap_bits = $lldp_caps->{$key};
        next unless $cap_bits;

        my $count = 0;
        foreach my $bit ( split //, $cap_bits ) {
            if ($bit) {
                push( @{ $lldp_cap{$key} }, $r_enums{$count} );
            }
            $count++;
        }
    }
    return \%lldp_cap;
}

sub lldp_media_cap {
    my $lldp    = shift;
    my $partial = shift;

    my $lldp_caps = $lldp->lldp_rem_media_cap_spt($partial) || {};

    # Encoded as BITS which Perl Net-SNMP implementation doesn't seem to
    # be able to enumerate for us, so we have to get it from the MIB
    # and enumerate ourselves
    my $oid = SNMP::translateObj( 'lldpXMedRemCapCurrent', 0, 1 ) || '';
    my $enums = (
        ( ref {} eq ref $SNMP::MIB{$oid}{'enums'} )
        ? $SNMP::MIB{$oid}{'enums'}
        : {}
    );
    my %r_enums = reverse %$enums;

    my %lldp_cap;
    foreach my $key ( keys %$lldp_caps ) {
        my $cap_bits = $lldp_caps->{$key};
        next unless $cap_bits;

        my $count = 0;
        foreach my $bit ( split //, $cap_bits ) {
            if ($bit) {
                push( @{ $lldp_cap{$key} }, $r_enums{$count} );
            }
            $count++;
        }
    }
    return \%lldp_cap;
}

#sub root_ip {
#    my $lldp = shift;
#
#    my $man_addr = $lldp->lldp_lman_addr() || {};
#
#    foreach my $key (keys %$man_addr) {
#        my @oids   = split(/\./, $key);
#        my $proto  = shift(@oids);
#        my $length = shift(@oids);
#        # IPv4
#        if ($proto == 1) {
#            my $addr = join('.',@oids);
#            return $addr if (defined $addr and $lldp->snmp_connect_ip($addr));
#        }
#    }
#    return;
#}

# Break up the lldpRemManAddrTable INDEX into common index, protocol,
# and address.
sub _lldp_addr_index {
    my $lldp = shift;
    my $idx  = shift;

    # LLDP-V2-MIB adds the destination address index
    my $fields = ( $lldp->_lldp_source() || '' ) eq 'v2' ? 4 : 3;

    my @oids = split( /\./, $idx );
    my $index = join( '.', splice( @oids, 0, $fields ) );
    my $proto = shift(@oids);
    shift(@oids) if scalar @oids > 4;    # $length

    # Some agents serve rows whose index stops before the address type or
    # the address, as a single number on some Cisco Fabric Interconnects
    return unless defined $proto and @oids;

    # IPv4
    if ( $proto == 1 ) {
        return ( $index, $proto, join( '.', @oids ) );
    }

    # IPv6
    elsif ( $proto == 2 ) {
        return ( $index, $proto,
            join( ':', unpack( '(H4)*', pack( 'C*', @oids ) ) ) );
    }

    # MAC
    elsif ( $proto == 6 ) {
        return ( $index, $proto,
            join( ':', map { sprintf "%02x", $_ } @oids ) );
    }

    # TODO - Other protocols may be used as well; implement when needed?
    else {
        return;
    }
}

1;
__END__

=head1 NAME

SNMP::Info::LLDP - SNMP Interface to the Link Layer Discovery Protocol (LLDP)

=head1 AUTHOR

Eric Miller

=head1 SYNOPSIS

 my $lldp = new SNMP::Info (
                             AutoSpecify => 1,
                             Debug       => 1,
                             DestHost    => 'router',
                             Community   => 'public',
                             Version     => 2
                           );

 my $class = $lldp->class();
 print " Using device sub class : $class\n";

 $haslldp   = $lldp->hasLLDP() ? 'yes' : 'no';

 # Print out a map of device ports with LLDP neighbors:
 my $interfaces    = $lldp->interfaces();
 my $lldp_if       = $lldp->lldp_if();
 my $lldp_ip       = $lldp->lldp_ip();
 my $lldp_port     = $lldp->lldp_port();

 foreach my $lldp_key (keys %$lldp_ip){
    my $iid           = $lldp_if->{$lldp_key};
    my $port          = $interfaces->{$iid};
    my $neighbor      = $lldp_ip->{$lldp_key};
    my $neighbor_port = $lldp_port->{$lldp_key};
    print "Port : $port connected to $neighbor / $neighbor_port\n";
 }

=head1 DESCRIPTION

SNMP::Info::LLDP is a subclass of SNMP::Info that provides an object oriented
interface to LLDP information through SNMP.

LLDP is a Layer 2 protocol that allows a network device to advertise its
identity and capabilities on the local network providing topology information.
The protocol is defined in the IEEE standard 802.1AB.

Create or use a device subclass that inherits this class.  Do not use
directly.

=head2 Inherited Classes

None.

=head2 Required MIBs

=over

=item F<LLDP-MIB>

=item F<LLDP-EXT-MED-MIB>

=item F<LLDP-EXT-DOT1-MIB>

=item F<LLDP-EXT-DOT3-MIB>

=item F<LLDP-V2-MIB>

=back

=head1 GLOBALS

These are methods that return scalar values from SNMP

=over

=item $lldp->hasLLDP()

Is LLDP is active in this device?

Note:  LLDP may be active, but nothing in C<lldpRemoteSystemsData> Tables so
the device would not return any useful topology information.

Also true when the device reports LLDP only through F<LLDP-V2-MIB>.

=item $lldp->lldp_sysname()

The string value used to identify the system name of the local system.  If the
local agent supports IETF RFC 3418, C<lldpLocSysName> object should have the
same value of C<sysName> object.

Nulls are removed before the value is returned.

(C<lldpLocSysName>)

=item $lldp->lldp_sysdesc()

The string value used to identify the system description of the local system.
If the local agent supports IETF RFC 3418, C<lldpLocSysDesc> object should
have the same value of C<sysDesc> object.

Nulls are removed before the value is returned.

(C<lldpLocSysDesc>)

=item  $lldp->lldp_sys_cap()

Returns which system capabilities are enabled on the local system.  Results
are munged into an ascii binary string, LSB.  Each digit represents a bit
from the table below:

=over

=item Bit 'other(0)' indicates that the system has capabilities other than
those listed below.

=item Bit 'repeater(1)' indicates that the system has repeater capability.

=item Bit 'bridge(2)' indicates that the system has bridge capability.

=item Bit 'wlanAccessPoint(3)' indicates that the system has WLAN access
point capability.

=item Bit 'router(4)' indicates that the system has router capability.

=item Bit 'telephone(5)' indicates that the system has telephone capability.

=item Bit 'docsisCableDevice(6)' indicates that the system has DOCSIS Cable
Device capability (IETF RFC 2669 & 2670).

=item Bit 'stationOnly(7)' indicates that the system has only station
capability and nothing else."

=back

(C<lldpLocSysCapEnabled>)

=item $lldp->lldp_loc_id()

The string value used to identify the chassis component associated with
the local system. A MAC address is returned colon separated, whether the
agent serves it as six octets or as text.

(C<lldpLocChassisId>)

=item $lldp->lldp_loc_id_type()

The type of encoding used to identify the chassis associated with the 
local system.

This is used by the above method to decode the octet string in C<lldpLocChassisId>

(C<lldpLocChassisIdSubtype>)

=item $lldp->lldp_v2_sys_cap()

Returns which system capabilities are enabled on the local system, from
F<LLDP-V2-MIB>. Munged into an ascii binary string, LSB, as
C<lldp_sys_cap()>, with three more bits: 'cVLANComponent(8)',
'sVLANComponent(9)' and 'twoPortMACRelay(10)'.

(C<lldpV2LocSysCapEnabled>)

=back

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=over

=item $lldp->lldp_id()

Returns the string value used to identify the chassis component associated
with the remote system. Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.
A MAC address is returned colon separated, whether the agent serves it as
six octets or as text.

(C<lldpRemChassisId>)

=item $lldp->lldp_if()

Returns the mapping to the SNMP Interface Table. Tries to cross reference
(C<lldpLocPortDesc>) with (C<ifDescr>) and (C<ifAlias>) to get (C<ifIndex>).
A value that several interfaces share does not match. When neither matches,
cross references (C<lldpLocPortId>) with (C<ifName>), then (C<ifDescr>).
If unable defaults to (C<lldpRemLocalPortNum>). Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.
F<LLDP-V2-MIB> rows carry the (C<ifIndex>) in their index.

=item  $lldp->lldp_ip()

Returns remote IPv4 address.  Returns for all other address types, use
lldp_addr if you want any return address type.

A neighbor that advertises several IPv4 addresses always returns the same one.
C<0.0.0.0>, loopback and link-local addresses are returned only when there is
no other.

A neighbor with a MAC chassis ID (C<lldpRemChassisIdSubtype>) that
advertises no IPv4 management address returns C<0.0.0.0>, which callers can
resolve by looking up C<c_id()>. C<0.0.0.0> marks a missing address: it is
not an address to store or contact.

Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item  $lldp->lldp_ipv6()

Returns remote IPv6 address, if known.  Returns for all other address types,
use lldp_addr if you don't care about return address type.

A neighbor that advertises several IPv6 addresses always returns the same one.
Unspecified, loopback and link-local addresses are returned only when there is
no other.

Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item  $lldp->lldp_mac()

Returns remote (management) MAC address, if known.  Returns for all other
address types, use lldp_addr if you don't care about return address type.

Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item  $lldp->lldp_addr()

Returns remote address.  Type may be any IANA Address Family Number.
Currently only returns IPv4, IPv6 or MAC addresses. If the remote device
returns more than one address type, this method will give only one. Which one
is returned is decided by chance, phase of the moon and Perl hash ordering.

Use lldp_mac, lldp_ip or lldp_ipv6 if you want a specific address type,
or lldp_addrs for every address.

Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item $lldp->lldp_addrs()

Returns reference to hash of array references: every remote management
address of each neighbor (C<lldpRemManAddrTable>). Returns IPv4, IPv6 and
MAC addresses, in that order, formatted as lldp_ip, lldp_ipv6 and
lldp_mac format them. A neighbor that advertises no address is absent.

Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item $lldp->lldp_port()

Returns remote port ID. Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item $lldp->lldp_platform()

Tries to return something useful from C<lldp_rem_sysdesc()> or
C<lldp_rem_sysname()>. Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item  $lldp->lldp_cap()

Returns hash of arrays with each array containing the system capabilities
supported by the remote system.  Possible elements in the array are
enumerated from C<LldpSystemCapabilitiesMap>. Falls back to F<LLDP-V2-MIB> when F<LLDP-MIB> reports no neighbors.

=item  $lldp->lldp_media_cap()

Returns hash of arrays with each array containing the media capabilities
supported by the remote system.  Possible elements in the array are
enumerated from C<LldpXMedCapabilities>.

=back

=head2 LLDP Remote Table (C<lldpRemTable>)

=over

=item $lldp->lldp_rem_id_type()

Returns the type of encoding used to identify the chassis associated with
the remote system.

(C<lldpRemChassisIdSubtype>)

=item $lldp->lldp_rem_id()

Returns the string value used to identify the chassis component associated
with the remote system.

(C<lldpRemChassisId>)

=item $lldp->lldp_rem_pid_type()

Returns the type of port identifier encoding used in the associated
C<lldpRemPortId> object.

(C<lldpRemPortIdSubtype>)

=item $lldp->lldp_rem_pid()

Returns the string value used to identify the port component associated with
the remote system.

(C<lldpRemPortId>)

=item $lldp->lldp_rem_desc()

Returns the string value used to identify the description of the given port
associated with the remote system.

Nulls are removed before the value is returned.

(C<lldpRemPortDesc>)

=item $lldp->lldp_rem_sysname()

Returns the string value used to identify the system name of the remote
system.

Nulls are removed before the value is returned.

(C<lldpRemSysName>)

=item $lldp->lldp_rem_sysdesc()

Returns the string value used to identify the system description of the
remote system.

Nulls are removed before the value is returned.

(C<lldpRemSysDesc>)

=item $lldp->lldp_rem_hw_rev()

Returns the string value used to identify the hardware revision of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemHardwareRev>)

=item $lldp->lldp_rem_fw_rev()

Returns the string value used to identify the firmware revision of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemHardwareRev>)

=item $lldp->lldp_rem_sw_rev()

Returns the string value used to identify the software revision of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemSoftwareRev>)

=item $lldp->lldp_rem_serial()

Returns the string value used to identify the serial number of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemSerialNum>)

=item $lldp->lldp_rem_vendor()

Returns the string value used to identify the manufacturer of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemMfgName>)

=item $lldp->lldp_rem_asset()

Returns the string value used to identify the asset number of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemAssetID>)

=item $lldp->lldp_rem_model()

Returns the string value used to identify the model of the
remote system. Nulls are removed before the value is returned.

(C<lldpXMedRemModelName>)

=item  $lldp->lldp_rem_media_cap_spt()

Returns which media capabilities are supported on the remote system. Results
are munged into an ascii binary string, LSB.

=item  $lldp->lldp_rem_media_cap()

Returns which media capabilities are enabled on the remote system. Results
are munged into an ascii binary string, LSB.

=item  $lldp->lldp_rem_sys_cap()

Returns which system capabilities are enabled on the remote system.  Results
are munged into an ascii binary string, LSB.  Each digit represents a bit
from the table below:

=over

=item Bit 'other(0)' indicates that the system has capabilities other than
those listed below.

=item Bit 'repeater(1)' indicates that the system has repeater capability.

=item Bit 'bridge(2)' indicates that the system has bridge capability.

=item Bit 'wlanAccessPoint(3)' indicates that the system has WLAN access
point capability.

=item Bit 'router(4)' indicates that the system has router capability.

=item Bit 'telephone(5)' indicates that the system has telephone capability.

=item Bit 'docsisCableDevice(6)' indicates that the system has DOCSIS Cable
Device capability (IETF RFC 2669 & 2670).

=item Bit 'stationOnly(7)' indicates that the system has only station
capability and nothing else."

=back

(C<lldpRemSysCapEnabled>)

=back

=head2 LLDP-V2 Remote Table (C<lldpV2RemTable>)

The F<LLDP-V2-MIB> (IEEE 802.1AB-2009) equivalents of the C<lldpRemTable>
methods above. Indexed by time mark, local C<ifIndex>, destination address
index and remote index.

=over

=item $lldp->lldp_v2_rem_id_type()

Returns the type of encoding used to identify the chassis associated with
the remote system.

(C<lldpV2RemChassisIdSubtype>)

=item $lldp->lldp_v2_rem_id()

Returns the string value used to identify the chassis component associated
with the remote system.

(C<lldpV2RemChassisId>)

=item $lldp->lldp_v2_rem_pid_type()

Returns the type of port identifier encoding used in the associated
C<lldpV2RemPortId> object.

(C<lldpV2RemPortIdSubtype>)

=item $lldp->lldp_v2_rem_pid()

Returns the string value used to identify the port component associated with
the remote system.

(C<lldpV2RemPortId>)

=item $lldp->lldp_v2_rem_desc()

Returns the string value used to identify the description of the given port
associated with the remote system.

Nulls are removed before the value is returned.

(C<lldpV2RemPortDesc>)

=item $lldp->lldp_v2_rem_sysname()

Returns the string value used to identify the system name of the remote
system. Nulls are removed before the value is returned.

(C<lldpV2RemSysName>)

=item $lldp->lldp_v2_rem_sysdesc()

Returns the string value used to identify the system description of the
remote system. Nulls are removed before the value is returned.

(C<lldpV2RemSysDesc>)

=item $lldp->lldp_v2_rem_sys_cap()

Returns which system capabilities are enabled on the remote system. Munged
as C<lldp_v2_sys_cap()>.

(C<lldpV2RemSysCapEnabled>)

=item $lldp->lldp_v2_rem_cap_spt()

Returns which system capabilities are supported on the remote system. Munged
as C<lldp_v2_sys_cap()>.

(C<lldpV2RemSysCapSupported>)

=back

=head2 LLDP-V2 Remote Management Address Table (C<lldpV2RemManAddrTable>)

=over

=item $lldp->lldp_v2_rman_addr()

Returns the interface numbering subtype of each remote management address.
The address itself is in the index.

(C<lldpV2RemManAddrIfSubtype>)

=back

=head2 LLDP-V2 Destination Address Table (C<lldpV2DestAddressTable>)

=over

=item $lldp->lldp_v2_dest_mac()

Returns the destination MAC address of each LLDP agent, keyed by the
destination address index used in C<lldpV2RemTable>.

(C<lldpV2DestMacAddress>)

=back

=cut
