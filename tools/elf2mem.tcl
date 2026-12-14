# elf2mem.tcl - ELF PT_LOAD bolutleri -> $readmemh (64 KB, taban 0x1000_0000)
#   vivado/tclsh: source tools/elf2mem.tcl  (argv: giris.elf cikis.mem)
lassign $argv elf out
set base 0x10000000
set size 0x10000
set f [open $elf rb]; set d [read $f]; close $f
if {[string range $d 0 3] ne "\x7fELF"} { error "gecersiz ELF: $elf" }
binary scan $d @28iu phoff
binary scan $d @42su phentsize
binary scan $d @44su phnum
for {set i 0} {$i < $phnum} {incr i} {
    binary scan $d "@[expr {$phoff + $i*$phentsize}]iuiuiuiuiu" type offset vaddr paddr filesz
    if {$type != 1 || $filesz == 0} continue
    if {$paddr < $base || $paddr + $filesz > $base + $size} { error "bolut bellek disinda" }
    binary scan [string range $d $offset [expr {$offset + $filesz - 1}]] cu* bytes
    set a [expr {$paddr - $base}]
    foreach b $bytes { set img($a) $b; incr a }
}
set f [open $out w]; fconfigure $f -translation lf
for {set w 0} {$w < $size/4} {incr w} {
    set v 0
    for {set k 0} {$k < 4} {incr k} {
        if {[info exists img([expr {$w*4+$k}])]} { set v [expr {$v | ($img([expr {$w*4+$k}]) << (8*$k))}] }
    }
    puts $f [format %08x $v]
}
close $f
puts "elf2mem: [array size img] bayt -> $out"
