## Instruction Set

- **ADDI** Rd, Rn, Imm12: Reg[Rd] = Reg[Rn] + ZeroExtend(Imm12).
- **ADDS** Rd, Rn, Rm: Reg[Rd] = Reg[Rn] + Reg[Rm]. Set flags.
- **B** Imm26: PC = PC + SignExtend(Imm26 << 2).
- **B.LT** Imm19: If (flags.negative != flags.overflow) PC = PC + SignExtend(Imm19 << 2).
- **BL** Imm26: X30 = PC + 4, PC = PC + SignExtend(Imm26 << 2).
- **BR** Rd: PC = Reg[Rd].
- **CBZ** Rd, Imm19: If (Reg[Rd] == 0) PC = PC + SignExtend(Imm19 << 2).
- **LDUR** Rd, [Rn, #Imm9]: Reg[Rd] = Mem[Reg[Rn] + SignExtend(Imm9)].
- **STUR** Rd, [Rn, #Imm9]: Mem[Reg[Rn] + SignExtend(Imm9)] = Reg[Rd].
- **SUBS** Rd, Rn, Rm: Reg[Rd] = Reg[Rn] - Reg[Rm]. Set flags.
