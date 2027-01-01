# SNMP::Info::Layer3::LancomSX
#
# Copyright (c) 2027 SNMP::Info Developers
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

package SNMP::Info::Layer3::LancomSX;

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer3;
use SNMP::Info::PortAccessEntity;

@SNMP::Info::Layer3::LancomSX::ISA = qw/
    SNMP::Info::Layer3
    SNMP::Info::PortAccessEntity
    Exporter
    /;
@SNMP::Info::Layer3::LancomSX::EXPORT_OK = qw//;

our ( $VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE );

$VERSION = '3.986002';

%MIBS = ( %SNMP::Info::PortAccessEntity::MIBS, %SNMP::Info::Layer3::MIBS, );

%GLOBALS = (
    %SNMP::Info::PortAccessEntity::GLOBALS,
    %SNMP::Info::Layer3::GLOBALS,

    # The LCOS SX MIBs are not in netdisco-mibs, so their objects are read
    # by OID, netdisco/netdisco-mibs#238

    # LCOS SX 5, LANCOM-SWITCHING-MIB: agentInventoryMachineModel,
    # agentInventorySerialNumber, agentInventorySoftwareVersion
    'sx5_model'  => '.1.3.6.1.4.1.2356.16.1.1.1.1.3.0',
    'sx5_serial' => '.1.3.6.1.4.1.2356.16.1.1.1.1.4.0',
    'sx5_fw'     => '.1.3.6.1.4.1.2356.16.1.1.1.1.13.0',

    # LCOS SX 4, LCOS-SX-MIB: lcsSystemInfoModelName,
    # lcsSystemInfoSeriesNumber, lcsSystemInfoFirmwareVersion
    'sx4_model'  => '.1.3.6.1.4.1.2356.14.1.1.1.2.0',
    'sx4_serial' => '.1.3.6.1.4.1.2356.14.1.1.1.13.0',
    'sx4_fw'     => '.1.3.6.1.4.1.2356.14.1.1.1.10.0',
);

%FUNCS
    = ( %SNMP::Info::PortAccessEntity::FUNCS, %SNMP::Info::Layer3::FUNCS, );

%MUNGE
    = ( %SNMP::Info::PortAccessEntity::MUNGE, %SNMP::Info::Layer3::MUNGE, );

sub vendor {
    return 'lancom';
}

sub os {
    return 'lcos-sx';
}

sub model {
    my $lancom = shift;

    return
           $lancom->sx5_model()
        || $lancom->sx4_model()
        || $lancom->SUPER::model();
}

sub serial {
    my $lancom = shift;

    return
           $lancom->sx5_serial()
        || $lancom->sx4_serial()
        || $lancom->SUPER::serial();
}

sub os_ver {
    my $lancom = shift;

    return $lancom->sx5_fw() || $lancom->sx4_fw();
}

1;

__END__

=head1 NAME

SNMP::Info::Layer3::LancomSX - SNMP Interface to LANCOM switches running
LCOS SX

=head1 AUTHOR

SNMP::Info Developers

=head1 SYNOPSIS

 # Let SNMP::Info determine the correct subclass for you.
 my $lancom = SNMP::Info->new(
                          AutoSpecify => 1,
                          DestHost    => 'myswitch',
                          Community   => 'public',
                          Version     => 2
                        )
    or die "Can't connect to DestHost.\n";

 my $class = $lancom->class();
 print "SNMP::Info determined this device to fall under subclass : $class\n";

=head1 DESCRIPTION

Subclass for LANCOM GS, IGS and XS switches running LCOS SX 4 or LCOS SX 5.
LANCOM routers running LCOS use L<SNMP::Info::Layer3::Lancom>.

The two LCOS SX generations report their model, serial number and version in
different MIBs. Each method reads the LCOS SX 5 object first, then the
LCOS SX 4 object.

=head2 Inherited Classes

=over

=item SNMP::Info::Layer3

=item SNMP::Info::PortAccessEntity

=back

=head2 Required MIBs

No vendor-specific MIB is required. The LCOS SX objects are queried using
numeric OIDs.

=head2 Inherited MIBs

See L<SNMP::Info::Layer3/"Required MIBs"> for its own MIB requirements.

See L<SNMP::Info::PortAccessEntity/"Required MIBs"> for its own MIB
requirements.

=head1 GLOBALS

These are methods that return scalar values from SNMP.

=head2 Overrides

=over

=item $lancom->vendor()

Returns C<'lancom'>.

=item $lancom->os()

Returns C<'lcos-sx'>.

=item $lancom->os_ver()

Returns the firmware version, from C<sx5_fw()> or C<sx4_fw()>.

=item $lancom->model()

Returns the model name, such as C<XS-5116QF>, from C<sx5_model()> or
C<sx4_model()>. Falls back to the C<sysObjectID>.

=item $lancom->serial()

Returns the serial number, from C<sx5_serial()> or C<sx4_serial()>. Falls
back to the serial number in F<ENTITY-MIB>.

=back

=head2 LCOS SX 5 Methods

=over

=item $lancom->sx5_model()

(C<agentInventoryMachineModel>)

=item $lancom->sx5_serial()

(C<agentInventorySerialNumber>)

=item $lancom->sx5_fw()

(C<agentInventorySoftwareVersion>)

=back

=head2 LCOS SX 4 Methods

=over

=item $lancom->sx4_model()

(C<lcsSystemInfoModelName>)

=item $lancom->sx4_serial()

(C<lcsSystemInfoSeriesNumber>)

=item $lancom->sx4_fw()

(C<lcsSystemInfoFirmwareVersion>)

=back

=head2 Global Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"GLOBALS"> for details.

=head2 Global Methods imported from SNMP::Info::PortAccessEntity

See documentation in L<SNMP::Info::PortAccessEntity/"GLOBALS"> for details.

=head1 TABLE METHODS

These are methods that return tables of information in the form of a reference
to a hash.

=head2 Table Methods imported from SNMP::Info::Layer3

See documentation in L<SNMP::Info::Layer3/"TABLE METHODS"> for details.

=head2 Table Methods imported from SNMP::Info::PortAccessEntity

See documentation in L<SNMP::Info::PortAccessEntity/"TABLE METHODS"> for
details.

=cut
