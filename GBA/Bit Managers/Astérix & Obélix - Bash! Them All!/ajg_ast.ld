/* link every section at its ROM address (Asterix & Obelix: Bash Them All!) */
SECTIONS {
  .ajgtext     0x080740D4 : { ajg_ast_sound.o(.ajgtext) }
  .callvia     0x08076050 : { ajg_ast_sound.o(.callvia) }
  .ajgrodata   0x08077468 : { ajg_ast_rodata.o(.ajgrodata) }
  .ajgdata1    0x08077AAC : { ajg_ast_data.o(.ajgdata1) }
  .ajgsamples  0x080F6DF4 : { ajg_ast_data.o(.ajgsamples) }
  .ajgdata2    0x08159EF4 : { ajg_ast_data.o(.ajgdata2) }
  /DISCARD/ : { *(.ARM.attributes) }
}
