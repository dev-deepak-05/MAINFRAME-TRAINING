//Z76775T  JOB (ACCT),'DEEPAK',CLASS=A,MSGCLASS=H,                                                              
//             MSGLEVEL=(1,1),NOTIFY=&SYSUID                                                                    
//    SET PGM=TELPGM49                                                                                          
//COMPILE  EXEC IGYWCL                                                                                         
//COBOL.SYSIN  DD DSN=Z76775.CBL(&PGM),DISP=SHR                                                                 
//COBOL.SYSLIB DD DSN=Z76775.TEL.COPYLIB,DISP=SHR                                                               
//LKED.SYSLMOD DD DSN=Z76775.LOAD(&PGM),DISP=SHR                                                                
