package SNMP::Info::Layer7::Viptela;

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer7;

our @ISA = qw/SNMP::Info::Layer7 Exporter/;
our @EXPORT_OK = qw//;
our ($VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE);

$VERSION = '3.985008';

%MIBS = (
    %SNMP::Info::Layer7::MIBS,
    'VIPTELA-DEVICES'     => 'vsmart',
    'VIPTELA-OPER-SYSTEM' => 'systemStatusVersion',
);

%GLOBALS = (
    %SNMP::Info::Layer7::GLOBALS,
    'os_ver'           => 'VIPTELA-OPER-SYSTEM::systemStatusVersion',
    'viptela_services' => 'VIPTELA-OPER-SYSTEM::systemStatusServices',
    'viptela_serial'   =>
        'VIPTELA-OPER-SYSTEM::systemStatusSystemChassisSerialNumber',
);

%FUNCS = (
    %SNMP::Info::Layer7::FUNCS,
);

%MUNGE = (
    %SNMP::Info::Layer7::MUNGE,
);

sub vendor { return 'cisco'; }
sub os     { return 'viptela'; }

sub model {
    my $viptela = shift;

    # vBond runs the vEdge Cloud image and identifies itself as one
    my $services = $viptela->viptela_services() || '';
    return 'vbond' if $services =~ /\bvbond\b/i;

    my $model = $viptela->SUPER::model();
    return 'vbond' if defined $model and $model eq 'vbondSoftware';
    return $model;
}

sub serial {
    my $viptela = shift;
    my $serial = $viptela->viptela_serial();

    # Virtual controllers return the literal string "None"
    return unless defined $serial and $serial =~ /\S/;
    return if $serial =~ /^\s*none\s*$/i;
    return $serial;
}

1;
__END__

=head1 NAME

SNMP::Info::Layer7::Viptela - SNMP Interface to Cisco Catalyst SD-WAN
(formerly Viptela) controllers

=head1 AUTHOR

SNMP::Info Developers

=head1 SYNOPSIS

 my $viptela = SNMP::Info->new(
     AutoSpecify => 1,
     DestHost    => 'vsmart',
     Community   => 'public',
     Version     => 2,
 );
 my $model   = $viptela->model();
 my $version = $viptela->os_ver();

=head1 DESCRIPTION

Support for Cisco Catalyst SD-WAN controllers (vSmart, vManage and vBond),
identified by enterprise 41916.

This class is for inventory only: vendor, model, OS and version. The
controllers report neither layer 2 nor layer 3 in C<sysServices>, so Netdisco
does not run macsuck or arpnip on them. The ARP table in F<VIPTELA-OPER-VPN>
is not implemented.

=head2 Inherited Classes

=over

=item SNMP::Info::Layer7

=back

=head2 Required MIBs

=over

=item F<VIPTELA-DEVICES>

=item F<VIPTELA-OPER-SYSTEM>

Both are available in the C<viptela> directory of netdisco-mibs.

=item Inherited Classes' MIBs

See L<SNMP::Info::Layer7> for its own MIB requirements.

=back

=head1 GLOBALS

=over

=item $viptela->vendor()

Returns C<cisco>.

=item $viptela->os()

Returns C<viptela>.

=item $viptela->os_ver()

Returns the software version (C<systemStatusVersion>).

=item $viptela->model()

Returns the name of the C<sysObjectID>, such as C<vsmart> or C<vmanage>.
Returns C<vbond> for a vEdge Cloud running the vBond service.

=item $viptela->serial()

Returns the chassis serial number, or undef if there is none, as on virtual
controllers.

=item $viptela->viptela_services()

Returns the active service, such as C<vBond> (C<systemStatusServices>).

=item $viptela->viptela_serial()

Returns the unfiltered chassis serial number
(C<systemStatusSystemChassisSerialNumber>).

=back

=head2 Globals imported from SNMP::Info::Layer7

See L<SNMP::Info::Layer7> for details.

=head1 TABLE METHODS

=head2 Table Methods imported from SNMP::Info::Layer7

See L<SNMP::Info::Layer7> for details.

=cut
