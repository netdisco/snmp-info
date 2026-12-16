# SNMP::Info::Layer2::MikrotikSwOS
#
# Copyright (c) 2026 SNMP::Info Developers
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

package SNMP::Info::Layer2::MikrotikSwOS;

use strict;
use warnings;
use base 'SNMP::Info::Layer2';

our $VERSION;

$VERSION = '3.985008';

our %MIBS = (
    %SNMP::Info::Layer2::MIBS,
    'MIKROTIK-MIB' => 'mtxrSystem',
);

our %GLOBALS = (
    %SNMP::Info::Layer2::GLOBALS,
    'serial1' => 'mtxrSystem.3.0',
);
our %FUNCS   = %SNMP::Info::Layer2::FUNCS;
our %MUNGE   = %SNMP::Info::Layer2::MUNGE;

sub vendor { return 'mikrotik'; }

sub os { return 'swos'; }

sub layers {
    my $self = shift;
    return $self->SUPER::layers() || '00000010';
}

sub model {
    my $self = shift;
    my $descr = $self->description() || '';
    return $1 if $descr =~ /\A(\S+)\s+SwOS(?:\s|\z)/i;
    return $self->SUPER::model();
}

sub os_ver {
    my $self = shift;
    my $descr = $self->description() || '';
    return $1 if $descr =~ /\A\S+\s+SwOS\s+v?(\d\S*)\s*\z/i;
    return;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer2::MikrotikSwOS - SNMP interface to MikroTik SwOS switches

=head1 AUTHOR

SNMP::Info Developers

=head1 SYNOPSIS

 my $swos = SNMP::Info->new(AutoSpecify => 1, DestHost => $switch);

=head1 DESCRIPTION

Supports the MikroTik CSS106-1G-4P-1S, CSS326-24G-2S+ and CSS610-8P-2S+
running SwOS or SwOS Lite. Interface and host forwarding entries use the
standard IF-MIB and BRIDGE-MIB methods.

=head2 Inherited Classes

=over

=item L<SNMP::Info::Layer2>

=back

=head2 Required MIBs

F<MIKROTIK-MIB>

=head2 Inherited MIBs

See L<SNMP::Info::Layer2/"Required MIBs">.

=head1 GLOBALS

=head2 Overrides

=over

=item $swos->vendor()

Returns C<mikrotik>.

=item $swos->os()

Returns C<swos>.

=item $swos->layers()

Returns the reported layers, or indicates Layer 2 if C<sysServices> is absent.

=item $swos->serial1()

Returns the hardware serial number (C<mtxrSystem.3.0>).

=item $swos->model()

Returns the model from C<sysDescr>.

=item $swos->os_ver()

Returns the SwOS firmware version from C<sysDescr>.

=back

=head2 Global Methods imported from SNMP::Info::Layer2

See L<SNMP::Info::Layer2/"GLOBALS">.

=head1 TABLE METHODS

=head2 Table Methods imported from SNMP::Info::Layer2

See L<SNMP::Info::Layer2/"TABLE METHODS">.

=cut
