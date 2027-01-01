package SNMP::Info::Layer7::Viptela;

use strict;
use warnings;
use Exporter;
use SNMP::Info::Layer7;

our @ISA = qw/SNMP::Info::Layer7 Exporter/;
our @EXPORT_OK = qw//;
our ($VERSION, %GLOBALS, %MIBS, %FUNCS, %MUNGE);

$VERSION = '3.986002';

%MIBS = (
    %SNMP::Info::Layer7::MIBS,
);

%GLOBALS = (
    %SNMP::Info::Layer7::GLOBALS,

    # VIPTELA-OPER-SYSTEM objects are read by OID until the MIB is in a
    # netdisco-mibs release, netdisco/netdisco-mibs#314: systemStatusVersion,
    # systemStatusServices, systemStatusSystemChassisSerialNumber
    'os_ver'           => '.1.3.6.1.4.1.41916.11.1.2.0',
    'viptela_services' => '.1.3.6.1.4.1.41916.11.1.31.0',
    'viptela_serial'   => '.1.3.6.1.4.1.41916.11.1.64.0',
);

%FUNCS = (
    %SNMP::Info::Layer7::FUNCS,
);

%MUNGE = (
    %SNMP::Info::Layer7::MUNGE,
);

# sysObjectID names from VIPTELA-DEVICES, until netdisco/netdisco-mibs#314 is
# released
my %MODELS = (
    1   => 'vsmart',
    2   => 'vmanage',
    3   => 'vbondSoftware',
    12  => 'vedgeCloud',
    101 => 'nfvis-ENCS5100',
    102 => 'nfvis-ENCS5400',
    103 => 'nfvis-UCSC-M5',
    104 => 'nfvis-UCSC-E',
    105 => 'nfvis-CSP2100',
    106 => 'nfvis-CSP2100-X1',
    107 => 'nfvis-CSP2100-X2',
    108 => 'nfvis-CSP-5444',
    109 => 'nfvis-CSP-5456',
    110 => 'nfvis-C8200-UCPE',
    111 => 'nfvis-C8200-UCPEVM',
    112 => 'nfvis-CSP-5400',
    113 => 'nfvis-CSP-5216',
    114 => 'nfvis-CSP-5228',
    115 => 'nfvis-CSP-5436',
    116 => 'nfvis-UCSC-C240-M6SN',
    117 => 'nfvis-UCSC-C240-M6N',
    118 => 'nfvis-UCSC-C240-M6SX',
    119 => 'nfvis-UCSC-C240-M6S',
    120 => 'nfvis-UCSC-C220-M6S',
    121 => 'nfvis-UCSC-C220-M6N',
    122 => 'nfvis-C8300-UCPE-1N20',
);

sub vendor { return 'cisco'; }
sub os     { return 'viptela'; }

sub model {
    my $viptela = shift;

    # vBond runs the vEdge Cloud image and identifies itself as one
    my $services = $viptela->viptela_services() || '';
    return 'vbond' if $services =~ /\bvbond\b/i;

    my $id = $viptela->id() || '';
    my ($device) = $id =~ /^\.?1\.3\.6\.1\.4\.1\.41916\.3\.2\.(\d+)\z/;
    my $model = defined $device ? $MODELS{$device} : undef;
    $model = $viptela->SUPER::model() unless defined $model;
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

No vendor-specific MIB is required. The F<VIPTELA-OPER-SYSTEM> objects are
queried using numeric OIDs.

=over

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

Returns the F<VIPTELA-DEVICES> name of the C<sysObjectID>, such as C<vsmart>
or C<vmanage>. Returns C<vbond> for a vEdge Cloud running the vBond service.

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
