# Makes the web build's small copy of the transcoder: ETC1S and UASTC only. (Version 2.50 can't be built without XUASTC as it is.)
undef $/; $_ = <STDIN>; my $n = 0;
$n += s/^(#include "basisu_(?:xbc7_decoder|dds_transcoder)\.(?:h|inl)")/\/\/ $1/mg;
$n += s/(\tnamespace arith_fastbits_f32\r?\n.*?\} \/\/ namespace arith_fastbits_f32)/#if BASISD_SUPPORT_XUASTC\n$1\n#endif/s;
$n += s/#endif \/\/ BASISD_SUPPORT_XUASTC(\r?\n\r?\nstatic inline bool blocks_same_solid_colors.*?)(bool basisu_lowlevel_xuastc_ldr_transcoder::transcode_slice\()/$1#endif\n\n$2/s;
die "the library changed: $n of 5\n" if $n != 5;
print;
