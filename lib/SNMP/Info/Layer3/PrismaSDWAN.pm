# SNMP::Info::Layer3::PrismaSDWAN - SNMP interface to Prisma SD-WAN ION devices
#
# Copyright (c) 2027 The SNMP::Info Developers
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
#     * Neither the name of the copyright holder nor the names of its
#       contributors may be used to endorse or promote products derived from
#       this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
# ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
# LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
# CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
# SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
# INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
# CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
# ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
# POSSIBILITY OF SUCH DAMAGE.
#

package SNMP::Info::Layer3::PrismaSDWAN;

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer3;

@SNMP::Info::Layer3::PrismaSDWAN::ISA       = qw/SNMP::Info::Layer3 Exporter/;
@SNMP::Info::Layer3::PrismaSDWAN::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.986002';

%MIBS    = %SNMP::Info::Layer3::MIBS;
%GLOBALS = %SNMP::Info::Layer3::GLOBALS;
%FUNCS   = %SNMP::Info::Layer3::FUNCS;
%MUNGE   = %SNMP::Info::Layer3::MUNGE;

sub vendor {
    return 'palo alto networks';
}

sub os {
    return 'prisma sd-wan';
}

sub model {
    my $self        = shift;
    my $description = $self->description() // '';

    return "ION $1"
        if $description =~ /\Aion\s+(\d[a-z0-9-]*)(?=\s*(?:\(|\z))/i;

    return $self->SUPER::model();
}

sub os_ver {
    my $self        = shift;
    my $description = $self->description() // '';

    return $1
        if $description
        =~ /\Aion\s+\d[a-z0-9-]*\s*\(\s*(\d[a-z0-9.-]*)\s*\)\s*\z/i;

    return $self->entity_derived_os_ver();
}

sub layers {
    my $self = shift;

    return $self->SUPER::layers() || '00000100';
}

sub interfaces {
    my ( $self, $partial ) = @_;

    # Preserve the port identifiers returned by the generic SNMP::Info class.
    return $self->i_index($partial);
}

sub i_subinterfaces {
    my $self = shift;

    my $stack = $self->i_stack_status() || {};
    return $self->SUPER::i_subinterfaces(@_) if keys %$stack;

    # ION can report tagged subinterfaces as Ethernet with no ifStackTable.
    # Raw ifName contains the parent name, while ifAlias is configurable.
    my $names    = $self->orig_i_name() || {};
    my $types    = $self->i_type()      || {};
    my %ethernet = map { $_ => $names->{$_} }
        grep {
        defined $names->{$_} && ( $types->{$_} // '' ) eq 'ethernetCsmacd'
        }
        keys %$names;

    my %parents;
    for my $index ( keys %ethernet ) {
        my $name = $ethernet{$index};
        push @{ $parents{$name} }, $index if $name =~ /\A[0-9]+\z/;
    }

    my %children;
    for my $index ( sort { $a <=> $b } keys %ethernet ) {
        my $name = $ethernet{$index};
        next unless $name =~ /\A([0-9]+)\.([1-9][0-9]{0,3})\z/;
        my ( $parent, $tag ) = ( $1, $2 );
        next if $tag > 4094 || @{ $parents{$parent} || [] } != 1;
        push @{ $children{ $parents{$parent}[0] } }, $index;
    }

    return \%children;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer3::PrismaSDWAN - SNMP interface to Prisma SD-WAN ION devices

=head1 AUTHOR

SNMP::Info Developers

=head1 SYNOPSIS

 my $info = SNMP::Info->new(
     AutoSpecify => 1,
     DestHost    => 'myrouter',
     Community   => 'public',
     Version     => 2,
 );

=head1 DESCRIPTION

Subclass for Palo Alto Networks Prisma SD-WAN ION appliances.

=head2 Inherited Classes

=over

=item L<SNMP::Info::Layer3>

=back

=head2 Required MIBs

See L<SNMP::Info::Layer3/"Required MIBs">.

=head1 GLOBALS

=head2 Overrides

=over

=item $info->vendor()

Returns C<palo alto networks>.

=item $info->os()

Returns C<prisma sd-wan>.

=item $info->model()

Returns the ION model from C<sysDescr>, or uses the inherited C<sysObjectID>
lookup.

=item $info->os_ver()

Returns the software version from C<sysDescr>, falling back to ENTITY-MIB.

=item $info->layers()

Returns C<sysServices>, with a Layer 3 fallback for agents that omit it.

=back

=head2 Global Methods imported from SNMP::Info::Layer3

See L<SNMP::Info::Layer3/"GLOBALS">.

=head1 TABLE METHODS

=head2 Overrides

=over

=item $info->interfaces()

Returns a reference to a hash mapping interface indexes to their C<ifIndex>
values, preserving identifiers from generic discovery.

=item $info->i_subinterfaces()

Returns a reference to a hash of parent C<ifIndex> values and arrays of child
C<ifIndex> values. Uses the inherited interface stack where available. When
C<ifStackTable> is empty, recognizes a numeric Ethernet C<ifName> and its
tagged Ethernet subinterfaces (for example, C<12> and C<12.220>).

=back

=head2 Table Methods imported from SNMP::Info::Layer3

See L<SNMP::Info::Layer3/"TABLE METHODS">.

=cut
