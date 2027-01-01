# Test::SNMP::Info::Layer3::LancomSX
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

package Test::SNMP::Info::Layer3::LancomSX;

use strict;
use warnings;
use Test::Class::Most parent => 'My::Test::Class';

use SNMP::Info::Layer3::LancomSX;

sub setup : Tests(setup) {
    my $test = shift;
    $test->SUPER::setup;

    # LCOS SX 5, values as an XS-5116QF reports them
    $test->{info}->cache(
        {   '_layers'      => 6,
            '_description' =>
                'LANCOM XS-5116QF System - 16XE, 5.20.0316RU6, Linux 4.14.174',
            '_id'         => '.1.3.6.1.4.1.2356.16.8.5116',
            '_sx5_model'  => 'XS-5116QF',
            '_sx5_serial' => '4000000000000001',
            '_sx5_fw'     => '5.20.0316RU6',
            'store'       => {},
        }
    );

    return;
}

# LCOS SX 4 answers only its own objects
sub _lcos_sx4 {
    my $test = shift;

    $test->{info}->clear_cache();
    $test->{info}->cache(
        {   '_layers'      => 2,
            '_description' => 'GS-3510XP',
            '_id'          => '.1.3.6.1.4.1.2356.14.8.3510',
            '_sx5_model'   => undef,
            '_sx5_serial'  => undef,
            '_sx5_fw'      => undef,
            '_sx4_model'   => 'GS-3510XP',
            '_sx4_serial'  => '4000000000000002',
            '_sx4_fw'      => '4.30.0439RU9',
            'store'        => {},
        }
    );
    return;
}

sub device_type : Tests(8) {
    my $test = shift;
    my $info = $test->{info};

    foreach my $case (
        [ '.1.3.6.1.4.1.2356.16.8.5116', 2 ],
        [ '.1.3.6.1.4.1.2356.16.8.6128', 6 ],
        [ '.1.3.6.1.4.1.2356.16.8.3510', 2 ],
        [ '.1.3.6.1.4.1.2356.14.8.3510', 2 ],
        [ '.1.3.6.1.4.1.2356.14.8.3510', 6 ],
        [ '.1.3.6.1.4.1.2356.14.8.3510', undef ],
        )
    {
        my ( $id, $layers ) = @$case;
        $info->{_id}     = $id;
        $info->{_layers} = $layers;
        is( $info->device_type(),
            'SNMP::Info::Layer3::LancomSX',
            "$id, sysServices " . ( $layers // 'not served' )
        );
    }

    $info->{_layers} = 78;
    foreach
        my $id ( '.1.3.6.1.4.1.2356.11.8.103', '.1.3.6.1.4.1.2356.600.6.310' )
    {
        $info->{_id} = $id;
        is( $info->device_type(), 'SNMP::Info::Layer3::Lancom',
            "LCOS router $id keeps its own class" );
    }

    return;
}

sub vendor : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'vendor' );
    is( $test->{info}->vendor(), 'lancom', q(Vendor returns 'lancom') );

    return;
}

sub os : Tests(2) {
    my $test = shift;

    can_ok( $test->{info}, 'os' );
    is( $test->{info}->os(), 'lcos-sx', q(OS returns 'lcos-sx') );

    return;
}

sub model : Tests(4) {
    my $test = shift;

    can_ok( $test->{info}, 'model' );
    is( $test->{info}->model(), 'XS-5116QF', q(LCOS SX 5 model) );

    $test->_lcos_sx4();
    is( $test->{info}->model(), 'GS-3510XP', q(LCOS SX 4 model) );

    $test->{info}{_sx4_model} = '';
    like(
        $test->{info}->model(),
        qr/[.]2356[.]14[.]8[.]3510\z/x,
        q(No model name falls back to the sysObjectID)
    );

    return;
}

sub serial : Tests(4) {
    my $test = shift;

    can_ok( $test->{info}, 'serial' );
    is( $test->{info}->serial(), '4000000000000001', q(LCOS SX 5 serial) );

    $test->_lcos_sx4();
    is( $test->{info}->serial(), '4000000000000002', q(LCOS SX 4 serial) );

    $test->{info}->clear_cache();
    is( $test->{info}->serial(), undef, q(No serial returns undef) );

    return;
}

sub os_ver : Tests(4) {
    my $test = shift;

    can_ok( $test->{info}, 'os_ver' );
    is( $test->{info}->os_ver(), '5.20.0316RU6', q(LCOS SX 5 version) );

    $test->_lcos_sx4();
    is( $test->{info}->os_ver(), '4.30.0439RU9', q(LCOS SX 4 version) );

    $test->{info}->clear_cache();
    is( $test->{info}->os_ver(), undef, q(No version returns undef) );

    return;
}

1;
