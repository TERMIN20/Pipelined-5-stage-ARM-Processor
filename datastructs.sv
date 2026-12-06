package datastructs;

    typedef enum logic [2:0] {
        BR_NONE,
        BR_B,
        BR_BL,
        BR_REG,
        BR_CBZ,
        BR_LT
    } branch_type_t;

    //control struct
    typedef struct packed {
        logic Reg2Loc;
        logic RegWrite;
        logic MemWrite;
        logic MemRead;
        logic ImmSel;
        logic FlagWrite;
        logic WriteDestSel;

        logic [1:0] ALUSrc;
        logic [1:0] RegWriteSel;
        logic [2:0] ALUOp;

        branch_type_t branch_type;
    } control_t;

    // IF to ID
    typedef struct packed {
        logic valid;
        logic [63:0] pc;
        logic [31:0] instruction;
    } if_id_t;

    //ID to EX
    typedef struct packed {
        logic valid;

        logic [63:0] pc;
        logic [31:0] instruction;

        logic [63:0] ReadData1;
        logic [63:0] ReadData2;

        logic [4:0] ReadRegister1;
        logic [4:0] ReadRegister2;
        logic [4:0] WriteRegister;

        control_t ctrl;
    } id_ex_t;

    // EX to MEM
    typedef struct packed {
        logic valid;

        logic [63:0] alu_result;
        logic [63:0] store_data;
        logic [63:0] pc_plus4;

        logic [4:0] WriteRegister;

        logic RegWrite;
        logic MemWrite;
        logic MemRead;

        logic [1:0] RegWriteSel;

    } ex_mem_t;

    // MEM to WB
    typedef struct packed {
        logic valid;

        logic [63:0] WriteData;
        logic [4:0] WriteRegister;

        logic RegWrite;

    } mem_wb_t;
        


endpackage
