//AUCDAILY JOB (AUCT,001),'AUCTORIX DAILY',CLASS=A,MSGCLASS=X,
//             NOTIFY=&SYSUID,REGION=0M
//*------------------------------------------------------------------*
//* AUCTORIX - end-to-end auction-day batch                          *
//*                                                                  *
//* Steps:                                                           *
//*   STEP010   AUCBID00   intake & validate                         *
//*   STEP020   AUCSORT    sort to bid book                          *
//*   STEP030   AUCALOC    allocate                                  *
//*   STEP040   AUCRPT     publish results                           *
//*------------------------------------------------------------------*
//STEP010  EXEC PGM=AUCBID00
//STEPLIB  DD DSN=AUCT.PROD.LOAD,DISP=SHR
//BIDIN    DD DSN=AUCT.PROD.BIDIN(0),DISP=SHR
//AUCMSTR  DD DSN=AUCT.PROD.AUCMSTR,DISP=SHR
//BIDJNL   DD DSN=AUCT.PROD.BIDJNL,DISP=SHR
//BIDREJ   DD DSN=AUCT.PROD.BIDREJ(+1),DISP=(NEW,CATLG,DELETE),
//            SPACE=(CYL,(5,2)),
//            DCB=(RECFM=FB,LRECL=132,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
//*
//STEP020  EXEC PGM=AUCSORT,COND=(0,LT)
//STEPLIB  DD DSN=AUCT.PROD.LOAD,DISP=SHR
//BIDJNL   DD DSN=AUCT.PROD.BIDJNL,DISP=SHR
//BIDBOOK  DD DSN=AUCT.PROD.BIDBOOK(+1),DISP=(NEW,CATLG,DELETE),
//            SPACE=(CYL,(20,5)),
//            DCB=(RECFM=FB,LRECL=256,BLKSIZE=0)
//SORTWK01 DD UNIT=SYSDA,SPACE=(CYL,(50,10))
//SYSOUT   DD SYSOUT=*
//*
//STEP030  EXEC PGM=AUCALOC,COND=(0,LT)
//STEPLIB  DD DSN=AUCT.PROD.LOAD,DISP=SHR
//BIDBOOK  DD DSN=AUCT.PROD.BIDBOOK(0),DISP=SHR
//BIDAWD   DD DSN=AUCT.PROD.BIDAWD(+1),DISP=(NEW,CATLG,DELETE),
//            SPACE=(CYL,(20,5)),
//            DCB=(RECFM=FB,LRECL=256,BLKSIZE=0)
//AUCMSTR  DD DSN=AUCT.PROD.AUCMSTR,DISP=SHR
//DLRAGG   DD DSN=AUCT.PROD.DLRAGG,DISP=SHR
//SYSOUT   DD SYSOUT=*
//*
//STEP040  EXEC PGM=AUCRPT,COND=(0,LT)
//STEPLIB  DD DSN=AUCT.PROD.LOAD,DISP=SHR
//BIDAWD   DD DSN=AUCT.PROD.BIDAWD(0),DISP=SHR
//AUCMSTR  DD DSN=AUCT.PROD.AUCMSTR,DISP=SHR
//RESULT   DD SYSOUT=*
//ADVICE   DD DSN=AUCT.PROD.ADVICE(+1),DISP=(NEW,CATLG,DELETE),
//            SPACE=(CYL,(2,1)),
//            DCB=(RECFM=FB,LRECL=132,BLKSIZE=0)
//TRACE    DD DSN=AUCT.PROD.TRACE(+1),DISP=(NEW,CATLG,DELETE),
//            SPACE=(CYL,(2,1)),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//SYSOUT   DD SYSOUT=*
