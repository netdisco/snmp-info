#!/usr/bin/perl
#
# snmpv3_protocols.pl
#
# Copyright (c) 2026 SNMP::Info Developers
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

use strict;
use warnings;

# Testing protocol names needs no MIB; without this net-snmp loads its
# default MIBs at the first session and reports any it cannot find
BEGIN { $ENV{MIBS} = '' }

use Getopt::Long;
use Pod::Usage;
use SNMP::Info;

my $help = 0;
GetOptions( 'help|h' => \$help ) or pod2usage(2);
pod2usage(1) if $help;

unless ( defined &SNMP::Info::snmpv3_protocols ) {
    die "This script needs SNMP::Info 3.985006 or later, but loaded "
        . "SNMP::Info $SNMP::Info::VERSION from $INC{'SNMP/Info.pm'}. "
        . "Upgrade SNMP::Info, or run the script from an SNMP::Info source "
        . "tree with: perl -Ilib contrib/util/snmpv3_protocols.pl\n";
}

my $protocols = SNMP::Info->snmpv3_protocols();
print 'Net-SNMP: ',  net_snmp_version($SNMP::VERSION), "\n";
print 'AuthProto: ', join( ', ', @{ $protocols->{auth} } ), "\n";
print 'PrivProto: ', join( ', ', @{ $protocols->{priv} } ), "\n";

# Net-SNMP's release tool sets the SNMP module's version to major +
# minor/100 + patch/10000 + fourth/100000, so 5.9.5.2 is 5.09052
sub net_snmp_version {
    my $module = shift;
    my $raw    = "(SNMP module $module)";
    return $raw unless defined $module and $module =~ /^\d+\.\d{1,5}$/;

    my ( $major, $digits ) = split /\./, sprintf( '%.5f', $module );
    my @parts = ( $major, map { $_ + 0 } $digits =~ /^(\d\d)(\d\d)(\d)$/ );
    pop @parts while @parts > 2 and $parts[-1] == 0;
    return join( '.', @parts ) . " $raw";
}

__END__

=head1 NAME

snmpv3_protocols.pl - List the SNMPv3 protocols the installed net-snmp accepts

=head1 SYNOPSIS

snmpv3_protocols.pl [-h]

=head1 DESCRIPTION

Prints the C<AuthProto> and C<PrivProto> names that the net-snmp library
behind the installed SNMP module accepts, using
C<SNMP::Info-E<gt>snmpv3_protocols()>. It contacts no device and sends no
packet. It needs SNMP::Info 3.985006 or later. To use a source tree, run
it from the tree's top directory:

 perl -Ilib contrib/util/snmpv3_protocols.pl

See "SNMPv3 Protocols" in L<SNMP::Info> for what the names mean.

=head1 OPTIONS

=over

=item B<-h>, B<--help>

Print this help.

=back

=cut
