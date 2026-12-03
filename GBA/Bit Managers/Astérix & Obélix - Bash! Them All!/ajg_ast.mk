# make -f ajg_ast.mk check ROM="Asterix & Obelix - Bash! Them All! (E) (M6).gba"
AS = arm-none-eabi-as
LD = arm-none-eabi-ld
OBJCOPY = arm-none-eabi-objcopy
ASFLAGS = -mcpu=arm7tdmi

ajg_ast.elf: ajg_ast_sound.o ajg_ast_rodata.o ajg_ast_data.o ajg_ast.ld
	$(LD) -T ajg_ast.ld -o $@ ajg_ast_sound.o ajg_ast_rodata.o ajg_ast_data.o

%.o: %.s
	$(AS) $(ASFLAGS) -o $@ $<

ajg_ast_data.o: ajg_ast_data.s ajg_ast_samples.bin

check: ajg_ast.elf
	python3 romcheck.py ajg_ast.elf "$(ROM)"

clean:
	rm -f *.o ajg_ast.elf
