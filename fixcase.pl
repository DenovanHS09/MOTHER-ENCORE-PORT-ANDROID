#!/usr/bin/perl
# Corrige referencias res:// cuya ruta solo difiere en mayúsculas/minúsculas
# del nombre real. Es necesario para Linux y Android, que sí distinguen el caso.
use strict;
use warnings;
use File::Find;
use File::Path qw(make_path);
use File::Basename qw(dirname);
use File::Copy qw(move, copy);

my (%idx, @text, %refs);
my @extensions = qw(tscn tres gd cfg godot shader gdshader cs);

find({ no_chdir => 1, wanted => sub {
    my $p = $File::Find::name;
    $p =~ s{^\./}{};
    return if $p eq '.';
    return if $p =~ m{^\.git(?:/|$)} || $p =~ m{^\.import(?:/|$)} || $p =~ m{^\.github(?:/|$)};
    return unless -f $p;

    my $key = lc $p;
    if (exists $idx{$key} && $idx{$key} ne $p) {
        die "Colisión de rutas que solo difieren por mayúsculas/minúsculas: $idx{$key} <> $p\n";
    }
    $idx{$key} = $p;
    push @text, $p if grep { $p =~ /\.\Q$_\E\z/i } @extensions;
}}, '.');

for my $f (@text) {
    open(my $fh, '<', $f) or die "No se pudo leer $f: $!\n";
    while (my $line = <$fh>) {
        while ($line =~ m{res://([^"'\)\r\n]+)}g) {
            my $ref = $1;
            # Godot permite subrecursos como escena.tscn::Resource.
            $ref =~ s/::.*\z//;
            $refs{$ref} = 1 if length $ref;
        }
    }
    close $fh or die "No se pudo cerrar $f: $!\n";
}

my ($fixed, $copied, $moved, $already_ok, $unmatched) = (0, 0, 0, 0, 0);
for my $ref (sort keys %refs) {
    if (-e $ref) {
        $already_ok++;
        next;
    }

    my $actual = $idx{lc $ref};
    if (!defined $actual || !-e $actual) {
        $unmatched++;
        next;
    }

    make_path(dirname($ref));
    if ($refs{$actual}) {
        copy($actual, $ref) or die "No se pudo crear alias $actual -> $ref: $!\n";
        $copied++;
    } else {
        move($actual, $ref) or die "No se pudo corregir ruta $actual -> $ref: $!\n";
        unlink "$actual.import" if -e "$actual.import";
        $moved++;
    }

    die "La ruta corregida no existe con el caso exacto esperado: $ref\n" unless -e $ref;
    $idx{lc $ref} = $ref;
    $fixed++;
    print "fixcase: $actual -> $ref\n";
}

print "fixcase: $fixed correcciones ($moved renombrados, $copied alias); ";
print "$already_ok referencias ya correctas; $unmatched sin coincidencia por nombre.\n";
