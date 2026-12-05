//Z76775R  JOB (ACCT),'DEEPAK',CLASS=A,MSGCLASS=H,
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID
//*----------------------------------------------------
//* STEP 1: DELETE OLD OUTPUT FILES
//*----------------------------------------------------
//CLEANUP  EXEC PGM=IEFBR14
//DD1      DD DSN=Z76775.TEL.CDR.VAL.PS,
//            DISP=(MOD,DELETE,DELETE),
//            UNIT=SYSDA,SPACE=(TRK,(1,1))
//DD2      DD DSN=Z76775.TEL.CDR.ERR.PS,
//            DISP=(MOD,DELETE,DELETE),
//            UNIT=SYSDA,SPACE=(TRK,(1,1))
//*----------------------------------------------------
//* STEP 2: REMOVE DUPLICATE CDRS (SAME CDR ID)
//*----------------------------------------------------
//DEDUP    EXEC PGM=SORT
//SYSOUT   DD SYSOUT=*
//SORTIN   DD DSN=Z76775.TEL.CDR.RAW.PS,DISP=SHR
//SORTOUT  DD DSN=Z76775.TEL.CDR.DEDUP.PS,DISP=OLD
//SYSIN    DD *
  SORT FIELDS=(1,12,CH,A)
  SUM FIELDS=NONE
/*
//*----------------------------------------------------
//* STEP 3: VALIDATE CDRS WITH TELPGM49
//*----------------------------------------------------
//EXECPGM  EXEC PGM=TELPGM49,COND=(0,NE,DEDUP)
//STEPLIB  DD DSN=Z76775.LOAD,DISP=SHR
//INCDR    DD DSN=Z76775.TEL.CDR.DEDUP.PS,DISP=SHR
//OUTVAL   DD DSN=Z76775.TEL.CDR.VAL.PS,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,SPACE=(TRK,(5,5),RLSE),
//            DCB=(RECFM=FB,LRECL=150,BLKSIZE=27900)
//OUTERR   DD DSN=Z76775.TEL.CDR.ERR.PS,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,SPACE=(TRK,(5,5),RLSE),
//            DCB=(RECFM=FB,LRECL=120,BLKSIZE=27960)
//SYSOUT   DD SYSOUT=*
