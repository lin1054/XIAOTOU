--if Debug then Debug.beginFile "PrecomputedHeightMap" end ---@diagnostic disable: param-type-mismatch
do
    --[[
    ===============================================================================================================================================================
                                                                    Precomputed Height Map
                                                                        by Antares
    ===============================================================================================================================================================
    
    GetLocZ(x, y)                               Returns the same value as GetLocationZ(x, y).
    GetTerrainZ(x, y)                           Returns the exact height of the terrain geometry.
    GetUnitZ(whichUnit)                         Returns the same value as BlzGetUnitZ(whichUnit).
    GetUnitCoordinates(whichUnit)               Returns x, y, and z-coordinates of a unit.

    ===============================================================================================================================================================

    Computes the terrain height of your map on map initialization for later use. The function GetLocZ replaces the traditional GetLocZ, defined as:

    function GetLocZ(x, y)
        MoveLocation(moveableLoc, x, y)
        return GetLocationZ(moveableLoc)
    end

    The function provided in this library cannot cause desyncs and is approximately twice as fast. GetTerrainZ is a variation of GetLocZ that returns the exact height
    of the terrain geometry (around cliffs, it has to approximate).

    Note: PrecomputedHeightMap initializes OnitInit.final, because otherwise walkable doodads would not be registered.

    ===============================================================================================================================================================

    You have the option to save the height map to a file on map initialization. You can then reimport the data into the map to load the height map from that data.
    This will make the use of Z-coordinates completely safe, as all clients are guaranteed to use exactly the same data. It is recommended to do this once for the
    release version of your map.

    To do this, set the flag for WRITE_HEIGHT_MAP and launch your map. The terrain height map will be generated on map initialization and saved to a file in your
    Warcraft III\CustomMapData\ folder. Open that file in a text editor, then remove all occurances of

    	call Preload( "
    " )
    
    with find and replace (including the quotation marks and tab space). Then, remove

    function PreloadFiles takes nothing returns nothing
	    call PreloadStart()

    at the beginning of the file and

        call PreloadEnd( 0.0 )
    endfunction

    at the end of the file. Finally, remove all line breaks by removing \n and \r. The result should be something like

    HeightMapCode = "|pk44mM-b+b1-dr|krjdhWcy1aa1|eWcyaa"

    except much longer.

    Copy the entire string and paste it anywhere into the Lua root in your map, for example into the Config section of this library. Now, every time your map is
    launched, the height map will be read from the string instead of being generated, making it guaranteed to be synced.

    To check if the code has been generated correctly, launch your map one more time in single-player. The height map generated from the code will be checked against
    one generated in the traditional way.

    --=============================================================================================================================================================
                                                                          C O N F I G
    --=============================================================================================================================================================
    ]]
    local HeightMapCode = "|A;+jR|DlE_F*+m-=|D_CxBh-k|CyEcFu+[-n+Th-t+n-z|E>DlBe-Gr|yi-q260|A;+u;|D#F)G;+l-;|ENCXBj-n|CQEVGm+<-E+F-rM+j-y|FcDoBd-Ro261|x*|A:+y~|D/F$G]+j-,|ECCLBh-k|CyEDGf+{-Suuy+l-y|EuCOA/-Uc261|x*|A;+u)|DpE)+^i-?|DLB.-~e+!|DoE]+T-Q#w+pw-v|C,BK-]G262|x*|A<+lFX}=f-&|Cd-<t1+fW>K-v~A+Dr-kPPDn262|x*|Br+dhnqi-oDzj5d+cb2-c+b-bhG263|x*|Ca+m-mJNp1+b13-bcrv263|x*|C>-Hze]P1P+P13-exo263|x*|Dd+k-B={:4+P11-blD166|Bx12Av10Bx12Av59x*|Ds+j-C:|Bg-?4+P11-bfyl14+ifc-ih146|Bx12Av10Bx12Av32BxAv25x*|C}+j-C?|A.-R5+P8iDk-C?12+gijhc1-fehgjb33|FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av14Db25Av52Bx12Av10Bx12Av29Bx6Av22x*|Ct+f-yYN+xy-cHOm+P8<|Dh+^|CZAx-c10+llgfeb1-bedfipc32|FZD>12FZAv14DbBx23DbAv13Db8Av10Db8Av9Bx12Av10Bx12Av28Bx8Av11Bx6Av2x*|BD+d-um+#|Dk+N-v|CCBj-Z+D7h|CJEc+v|DcBa-&9+johedc1b-bccdgpl32|D>14Av14DbBx23DbAv13Db8Av10Db8Av9Bx12Av10Bx12Av25BxAvBx10Av10Bx6Av2x*|AQ-ef|BLDEE*+[-z|D>CjAX+n7C|CrDu-b|CjA<-Z9+vkfbcbb1-bbbcfmt32|FZD>12FZAv14DbBx23DbAv8Bx4Db8Av5Bx4Db8Av9Bx12Av10Bx12Av23Bx15Av9Bx6Av2x*|As+dg|CjEpF,+_-A|E.C[A$-G+P5bjKu-mWuB8+orgd1b1b1-bbbbdixe31|FZD>13Av14DbBx23DbAv8Bx3+..8|Av5Bx3+..8|Av9Bx12Av10Bx12Av19Bx24Av4Bx6Av2x*|As+di|CoEpF[+]-B|E)C!AW+p2-b+b1-b1+b-b+i-elxl8+wpdc7-b2dM24|D>21FZAv14DbBx23DbAv8Bx3+..8|Av5Bx3+..8|Av9Bx12Av10Bx12Av19Bx24Av4Bx6Av2x*|AN+ci|B]DAE$+Q-A|D)B}AH+E6-b2cfqs9+xoeb8-b1biG23|D>22Av14DbBx23DbAv8Bx3+..8|Av5Bx3+..8|Av9Bx12Av10Bx12Av19Bx24Av4Bx6Av2x*|BT+p-ki+N<K-y|ClA:+c8-b1psi10+xnec7-b2cmB23|D>21FZAv14DbBx23DbAv8Bx4Db8Av5Bx4Db8Av9Bx12Av10Bx12Av19Bx24Av4Bx6Av2x*|CS+s-sUQ1+D-fPU+z-f6bbws12+uofc1b5-cbdgtl23|D>22Av14DbBx23DbAv12BxDb8Av9BxDb8Av9Bx36Av19Bx24Av4Bx6Av2x*|Do+u-u&*&+CFf-Ehxf4bfqu13+pohdbbb3-cddfnq24|D>21FZAv14DbBx23DbAv12BxDb8Av9BxDb8Av9Bx36Av23Bx15Av9Bx6Av2x*|Dy+u-u(!&+W|C<+q-}|A/+e-k1b1bgky14+iojgccb2-bedgjqd32|FZD>13Av14DbBx23DbAv52Bx36Av23Bx14Av10Bx6Av2x*|C}+t-t&QC+]|DC+q|CK-*Tkcbdhms16+olifcc2-dfghlk33|D>13FZAv14DbBx23DbAv62Bx16Av33Bx16Av8Bx6Av2x*|Ck+r-rWI+lW]e-=CKnecgoq17+dmkjfc1-bfiikj34|FZD>13Av14DbBx23DbAv62Bx16Av33Bx19Av5Bx6Av2x*|Bf+k-kHo+GCn-f+m-Cvjdfjr20+llmfb-dlmmc35|D>13FZAv14DbBx23DbAv62Bx16Av32Bx20Av15x*|As+d3mv-D+ug-kgddfd23+rpc-dBe37|FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av14Db25Av67Bx8Av35Bx20Av15x*|x*Av204Bx8Av35Bx20Av15x*|x*Av204Bx8Av35Bx20Av15x*|x*Av150Db8Av10Db8Av24Bx8Av35Bx20Av15x*|x*Av150Db8Av10Db8Av24Bx8Av35Bx20Av5Bx6Av2x*|x*Av145Bx4Db8Av5Bx4Db8Av24Bx8Av35Bx20Av5Bx6Av2x*|x*Av76BOAv67Bx3+..8|Av5Bx3+..8|Av24Bx8Av35Bx20Av5Bx6Av2x*|x*Av38+e-e32+l|B!+QSm-h+mB|Av64Bx3+..8|Av5Bx3+..8|Av24Bx8Av34Bx21Av5Bx6Av2x*|x*Av8+nw-c+d-kA22+sng1-bmqi25+z|B#+rLSzpceg-kj|BD-Wqfc1c+cbb-c1+c1d-bble45|Bx3+..8|Av5Bx3+..8|Av24Bx8Av34Bx18Av8Bx6Av2x*|x*Av7+umib-bess18+boljg3-dk+o-Gjb21+&|CS+Sumngdc3-x>|BH-Prdb1+b6b1-cmn45|Bx4Db8Av5Bx4Db8Av24Bx8Av34Bx17Av9Bx6Av2x*|x*Av6+vmfdb1-cirp16+ipifeb1b-b+b4-Pb19+q|C;+&redccb3-dmL;|BB-Qkb1b+b7-cnn49|BxDb8Av9BxDb8Av24Bx8Av34Bx16Av10Bx6Av2x*|x*Av5+umgcbb1-bdfmv14+bvkgcbb10-Q18|C&+#udb1b5-cix&|B!-&udb1+b6-bcnn49|BxDb8Av9BxDb8Av24Bx8Av34Bx16Av10Bx6Av2x*|x*Av4+orgdbb3-bdfkwb12+mrie1b12-Q17|De+?fb7-bbguW^?Dgb+b7-bcnn10|Db25Av67Bx8Av38Bx12Av10Bx6Av2x*|x*Av3+bBjdb1b4-ccfot12+uqf1b12-jH17|Dw+Td2b1-b+b1-bbbfsU*#Gj9bcnn10|DbBx23DbAv67Bx8Av38Bx12Av10Bx6Av2x*|x*Av3+vpeb1b6-bditl11+Jfc13-cDl16|D}-n+lc7-bbcfvX|B*-[Ef9bcom10|DbBx23DbAv62Bx16Av35Bx12Av10Bx6Av2x*|x*Av2+dIeb9-bbdirm9+lAf9-b+b2-cmvh17|D}8-b1bdjz)|BX-$v8b2dol10|DbBx23DbAv62Bx16Av37Bx4Av16Bx6Av2x*|x*Av2+Q13-bcdgnr8+Dlbb7-cb1+b-flnl18|D}8-b1beoL,|Bz-Sg8b2dol10|DbBx23DbAv62Bx16Av37Bx4Av16Bx6Av2x*|x*Av2+Q14-bcehtj7+Fic1b5-gffil1h19+i|D}7-b2bhy?|BY-Zwc9b1cnn10|DbBx23DbAv52Bx36Av59x*|x*Av2+Bp12-b1bejti7+qA-c+bb4-flth23+k|D}1-b+b2-b+b1-b1clP|B/-.Ad4b6b1jt10|DbBx23DbAv52Bx36Av59x*|x*Av2+pB12-b1bdmtg6+Bp3-c+c2-ciyi24|D}-k+ibb-b5bdt;|Bx-Qf2b8b1com10|DbBx23DbAv13Db8Av10Db8Av9Bx36Av25Bx12Av20x*|x*Av2+eGfb9-b1bccjzc5+ssfb6-cmC3+,|E$DUCpA<-Z16+e|DH+Jc5-b2iT|BX-&sb1b9b1erh10|DbBx23DbAv13Db8Av10Db8Av9Bx12Av10Bx12Av25BxAv10BxAv20x*|x*Av3+Amcc9-d+d1-qkq6+wrc1-c+d3-cdox2+Q|H>-k|GvD;BJAv17Dr+Xe-b1+b1-b1c+b-j[|Bl-Ic+b-b10bbgv11|DbBx23DbAv8Bx4Db8Av5Bx4Db8Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av3+dCgccb9-bcjE6+wqb4d-beqtc1+Q|I{K:JTH[E!BMAv17C[+#jjcb1-bcejl)|A}-u1b12cjs11|DbBx23DbAv8Bx3+..8|Av5Bx3+..8|Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+rpk10-b1ciDc6+N6b-mC2|D^GGJ~+u-L|HEEpBm-#18|CW+~njc-bdgllL|BS-)m1b12bjt11|DbBx23DbAv8Bx3+..8|Av5Bx3+..8|Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+Amdb9-bbbiF7+N6-cur2|DAFPH)+~|HXF$C#AN-s19|CU+OEf1-gkxH|BV-!rc1b12bjt11|DbBx23DbAv8Bx3+..8|Av5Bx3+..8|Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+Fjbb8-b1bbjE6+zo7-zo2|B,DzE;+n-J|C/A}-Y21|CB+hBm-itm{Rrd1b14kt11|DbBx23DbAv8Bx4Db8Av5Bx4Db8Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+Hhb1b7-b1bcjD6+An7-Bm3+eLo-zE25+S|B*-trpzncb+b1-b16D9|Db25Av12BxDb8Av9BxDb8Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+Ghbb1b-b+b-b1+b-b2bcmA6+ssd5-bmA34+us-ecbc22D47|BxDb8Av9BxDb8Av9Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+zmdb10-bcmA7+Gh6-gsp34+tic23-hw87|Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av4+gwk1c10-dox6+bFh6-bmA34+vgc23-cgv86|Bx12Av10Bx12Av25BxDb9AvBxAv20x*|x*Av5+fph-h+gdeb1-bc+bf-bbtq6+fHb6-beqs32+omcb-b3+b17-b1cpl148|BxDb9AvBxAv20x*|x*Av12+i1-i3+m-m8+wpc6-bbeun30+okcc-bdcb+cbb1e-b+b12-b1cgu148|Bx12Av20x*|x*Av28+rtd4-b3bkB29+mj1-bbcne6+ui3b7-b2bkr182|x*|x*Av29+Hfb1oAq-cuAkhE29+bl-jd11+vg1b1b4-b4bjs182|x*|x*Av29+vocqLQy-czUMqD44+dpfcbbb1b-b4bbjr182|x*|x*Av30+koR)|DjEJ+(-Z|C~Bo-Xt46+kiedc1b2-b2bcmm46|Db8Av10Db8Av106x*|x*Av32+Z=|DDFFG!FZDDBf-=49+ikedb-b+b1-bbchp47|Db8Av10Db8Av106x*|x*Av33+,q|C^Ej-b|CrAv52+med2b1-dhk43|Bx4Db8Av5Bx4Db8Av106x*|x*Av36+f-f55+febb-ffb45|Bx3+..8|Av5Bx3+..8|Av106x*|x*Av145Bx3+..8|Av5Bx3+..8|Av106x*|x*Av78-O+Fm-mG+P61|Bx3+..8|Av5Bx3+..8|Av106x*|x*Av78+bKm-hFl61|Bx4Db8Av5Bx4Db8Av106x*|x*Av78+zDt-evOi64|BxDb8Av9BxDb8Av72Bx12Av20x*|x*Av78+EGqf-nBJi1T+T60|BxDb8Av9BxDb8Av72BxAv10BxAv20x*|x*Av78+BJsj-fptrlig1+jf2-ddelb153|BxDb9AvBxAv20x*|x*Av78+xKvm1-ghifdhdc+fd-d+b-bbeAz152|BxDb9AvBxAv20x*|x*Av78+sMxme1-cdbcdbb+ddc-b2ipEK151|BxDb9AvBxAv20x*|x*Av78+qNypeb-bb2bb+bcb2b-ccirEP150|BxDb9AvBxAv20x*|x*Av66+g-ce9+rLzqeb4-b+b3b1-b1bdfpOK149|BxDb9AvBxAv20x*|x*Av65+ef-bee8+vIzqeb5b-b6b1cjC:149|BxDb9AvBxAv20x*|x*Av65+ge1-cdeb4+bitDApdb13-b1bgz?j148|BxDb9AvBxAv20x*|x*Av65+ge2-bbb2+b1bgsDzleb6-b+b2-b2b1bjz$n148|BxDb9AvBxAv20x*|x*Av65+hd4-b3+bbfmOwjdb10-b2b1djxWs148|BxDb9AvBxAv20x*|x*Av65+ic8b1ei)pgd12-b1bbdkyXo46|Db8Av10Db8Av72BxDb9AvBxAv20x*|x*Av43BxAvBx1Av17+hd4b5f&rjfc12-bbbbdlAXk46|Db8Av10Db8Av72Bx12Av20x*|x*Av45Bx2Av16+ff1b9{mhcb12-bbbbflBWi41|Bx4Db8Av5Bx4Db8Av106x*|x*Av34BxAv10DbBx1Av15+ff1b8.ojeb12-b1bbcfnBVg41|Bx3+..8|Av5Bx3+..8|Av58BxAv46x*|x*Av35Bx2AvDbBx5DbBx1Av15+ge1b8<lgd12-b2bbdfoDUd41|Bx3+..8|Av5Bx3+..8|Av28+ild-bbbhm19|Bx6Av43x*|x*Av32Db2BxAvBx1DbE&1Bx7Av14+hd1b9|BS+eb3-b10b1behpEU+c41|Bx3+..8|Av5Bx3+..8|Av27+oic2b-bckm17|Bx8Av42x*|x*Av30BxDb1GGE&DbBxDb1E&1BxE&Bx7Av13+hd1b8|BO+hc3-bcb1b+bbbb3-b1cfksCQ)+?40|Bx4Db8Av5Bx4Db8Av25+secb5-bdqf13|BxAvBx10Av41x*|x*Av29Db1E&GG2E&Db2Bx11Av13+ge1b8|BT+db1-b1dehgc1+ffgdbb1-bcgltzN$+(44|BxDb8Av9BxDb8Av26+z8-biq11|Bx15Av40x*|x*Av28Db1E&2GGE&DbBxDbBx13Av12+ge1b7|BG+nd3-eimpnib+glrnhec1-cdiowL)+P44|BxDb8Av9BxDb8Av26+z7-b1dv7|Bx19Av40x*|x*Av27BxDbE&BxE&1Db1BxDbBx14Av12+ic1b5huVqb2-cktxw5+nyukgcegi1-rR{+l102z6-b1cse6|Bx19Av40x*|x*Av26Db1Bx24Av10+bib2b4huWq2-bitDt7+fFvlirDKv-m&|A.-R101+z8-bdv7|Bx20Av5Bx12Av20x*|x*Av25DbBx28AvBx1Av5+dgb3b4vVpfb-dqCB6A2+LFtqE;|D~+$-i_|B?Av101+xc6-bbgr7|Bx19Av6BxAv10BxAv20x*|x*Av25Bx31Av6+cgbb2b4nqOme-juIh5A3+oNDtN|DyE/F>-g|E!CVAv100+sg2b-b+b2-bdqf7|Bx19Av6BxDb9AvBxAv20x*|x*Av25Bx28DbBxAv8+efb4b3nvCm-izA5A5+RHwJ|DBFSHd-g|FmCSAv100+ecmg2b1-bcph12|Bx15Av6BxDb9AvBxAv20x*|x*Av24Bx33Av6+bhbb3b4pvs-fyK1+A-A8+KNyK|DFF!H=-R|E&B}Av103+rgb2-eim15|Bx12Av7BxDb9AvBxAv20x*|x*Av25Bx33Av6+hc1b3b2fdkm-dus11+KPAO|DVGMH?GODQA_-S105+gf-l21|Bx8Av8BxDb9AvBxAv20x*|x*Av25Bx33Av6+hc1b3b2ecdf-esd11+RTK&|EtGR+k|EQB,Av131BxAvBx4Av9BxDb9AvBxAv20x*|x*Av24BxAvBx33Av5+fe3b1b3fbb-gm12+([=|DXFF+)|FhCTAv135BxAv12BxDb9AvBxAv20x*|x*Av24BxAvBx33Av5+dfb3bb2e1b1-fl11+l=|CrDSFxGF-k|EiBFAv149BxDb9AvBxAv20x*|x*Av25Bx34Av5+cfc1-b1+b1c1e1b1-cig10+A,|C)ELGt+_-!|EoBn-*149|BxDb9AvBxAv20x*|x*Av24Bx34Av6+cfb1-b1b1+cddb3-ckd8+bL#|DnFmG_+$-:|ECBIAv149BxDb9AvBxAv20x*|x*Av24BxE&1Bx31Av6+ee2-bed1+efebb1b-bcje7+nD,|DDFRHD+?-&|FmCqAv149BxDb9AvBxAv20x*|x*Av22Bx35Av7+edb-bbfb1+dfdcbb3-cggb2+deffs)|DoFMHRI&-v|GJDsAv73D{B;+I-x|A=-M70|Bx12Av20x*|x*Av22BxAvBxE&Bx31Av8+eb1b-dd+bedccc1b3-cdc+bd1ccbhL|CPE#HqI#+m|HBEnBg-?69+;<|DTFEHbE)-l|DBBt->103|x*|x*Av11Bx45Av9+f-cd+dd1bbbbbcbb3-b1b+b1b1bbcq*|D)GuIz+Q|H]E$B<Av68+;-c|CqEgGsIsGp+k-(|DXB]Av102x*|x*Av11Bx44Av10+I-uo1+ee1b1bbbbb1b-b2b1+c-b+bb1cjR|C?FcG.+#-N|FDCBAv44Bx8Av13+;2}|D#GlIoJQHi-q|FJD~CtAN-s100|x*|x*Av11Bx42Av11+p[-[p2+hc5bbc1-bdcc+bdec1bbhH|CpD{FQ+;-J|D<B:Av44Bx8Av12+;3H|DaFdG*IzJZ+p|GkFjD[CRBs-<99|x*|x*Av11Bx47Av6+b~-,g2+gcb1-bdeb+cd-ccb4+ggdbbfu]|C:Ee+$-P|CBAU-z44|Bx8Av12+;4V|DrEQF(Hv+,I-lJ|EG-.|Cy-X|AR-w20|BxAv26BxAv46x*|x*Av11Bx47Av7+o-nb2+bfb-bdd12+eidbdkAY(x-R|AK-p40|Bx13Av12+;5C-Ge|DgFVG<+KUH-J|D#-[|B,AE-j16|Bx6Av20Bx6Av43x*|x*Av11Bx48Av30+cjdcdjpj-wE42|Bx13Av11+;7-;2+S|D=FZHi+_-fx$|CDA,-Q15|Bx8Av18Bx8Av42x*|x*Av11Bx46Av9+d-d23+fc1b-i45|Bx13Av12+;6-;4|DGFpGy+Jl-O|FwAS-x12|BxAvBx10Av14BxAvBx10Av41x*|x*Av11Bx34-b1+b2-b+b5|Av10+f-f77|Bx8Av12+;6-lZ3+<|C}Es+?w-v,|C*Av10Bx15Av11Bx15Av6Bx12Av20x*|x*Av11Bx31+gmke-b1cgbcfjg1|Av11+c-c77|Bx8Av12+;6-fjQg1+A(=?D-jX|Av7Bx19Av7Bx19Av6BxAv10BxAv20x*|x*Av11Bx29-b+oxurkpe-iswmgkn|Av91Bx1DbBx5Av13+;6-fgb+bgfjlc-clj;6|Bx19Av7Bx19Av6BxDb9AvBxAv20x*|x*Av11Bx26+dhhsECFxyo-dtzHEqfm|Av91Bx3Av19+;13-b+b2-;6|Bx20Av6Bx20Av5BxDb9AvBxAv20x*|x*Av11Bx25+goloIQTNCwsl-pL()Bp|Av3+rgc-cge3+if-fi12n88+;15-;7|Bx19Av7Bx19Av6BxDb9AvBxAv20x*|x*Av11Bx24+gtttK[YXDBDzj-pS;<&Bq|AvB]-ub+gc-cgke3b+b59|Av45+;12-;7|Bx19Av7Bx19Av6BxDb9AvBxAv20x*|x*Av11Bx23+duzLN=;TPBwFwe-sW_|EBDx-KvwCvc+hc-chkk64|Av47+;10-;11|Bx15Av11Bx15Av6BxDb9AvBxAv20x*|x*Av11Bx22+euCQSP}.VFpvww-gwV*|EVDC-NxwDv+bhd-dhkn+b63|Av36+;1-;9+;8-;14|Bx12Av14Bx12Av7BxDb9AvBxAv20x*|x*Av11Bx21+enAK)UP{;Wxdrlp-mCQ*|EJDs-KAvCt+fhc-chkk61|Av37+;5-;7+;7-;18|Bx8Av18Bx8Av8BxDb9AvBxAv20x*|x*Av11Bx21+krDP:VO]=Uq-h+l1d-qEJ_|D}C*-CyvBp+kgc-cgke61|Av36+;3ffc-c<7+;5-;20|BxAvBx4Av20BxAvBx4Av9BxDb9AvBxAv20x*|x*Av11Bx20-b+nuCS[VHR&Oq-ifhnqCJ?|Du-)zxrug+egc-cge62|Av8Bx8Av18+;2fole-f|Av10+;1-;24|BxAv26BxAv12BxDb9AvBxAv20x*|x*Av11Bx21+oFEUUQAvLBmc-ijzCJFUZHvrrn3b+b64|Av8Bx8Av16+;4pyQ]C-s=|Av77BxDb9AvBxAv20x*|x*Av11Bx20+evGIUNFvmibki-fwzyDDPGsqnn70|Av8Bx8Av15+;5B$|D!FC+:-x|EKCPAv76Bx12Av20x*|x*Av11Bx19+exuIPQOueb-hjmgmwGxvwvpmjg71|Av3Bx13Av14+;5-j$1|DSHY+/-G|GLEbB>Av109x*|x*Av11Bx18+enCGTOADxf-btDGEICsoommc74|Av3Bx13Av13+;6-oW1|DgJc+<-N|HUE<CwAv109x*|x*Av11Bx18+krS=ZKmenc-dwMWTNBjked76|Av3Bx13Av11+;8-Ss1|DXJc+}-N|HTE>CtBh-:108|x*|x*Av25Bx3-b+nH=|D$+(Cf-s1cmBNZ!Kzg79|Av8Bx8Av10+;9-;2|EVHY+/|E{GKA=-M+;1-;107|x*|x*Av25Bx4+k&/|Ep+=z-hDt1nCO$(Hz+b79|Av8Bx8Av10+;9-;2|DJFAC<-A|Bp-/111|x*|x*Av25Bx4+e/|DDEP+)w-mGHgsDOVZGw+b79|Av8Bx1DbBx5Av9+;10-;1+F|CsAv115x*|x*Av25Bx4-b+}|DFEN+]z-fDPhuIRUXHr80|Av8Bx3Av15+;10foq|Av115x*|x*Av25Bx4-b+)|Di+>.H1-CJhvHT!RFk80|Av28+;11f-*116|x*|x*Av25Bx4-b+J|C?D}+_B-oHvhuHSXQyd80|Av29+;9-;30|FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av38Bx12Av20x*|x*Av25Bx5+G~>ZC-gGxhtGPPMn81|Av55+;-;13|FZD>12FZAv38BxAv10BxAv20x*|x*Av25Bx5+O.;Qr-jBGkwCGIyh81|Av54+;1-;13|D>14Av38BxDb9AvBxAv20x*|x*Av25Bx4+eU=$Ih-rFJjsBAtlk81|Av42+;1-;+;-;6+;2-;13|FZD>12FZAv38BxDb9AvBxAv20x*|x*Av25Bx4+kV[Oxj-mFGmuAwjlm+b80|Av41+;7-;1+;5-;12|FZD>13Av38BxDb9AvBxAv20x*|x*Av25Bx3-b+qJ]TCd-xOphptztlk81|Av24Bx8Av6+;16-;4|D>21FZAv38BxDb9AvBxAv20x*|x*Av25Bx4+rA);Jf-DHdiszCDvh81|Av1Bx13Av8Bx8Av6+;15-;5|D>22Av38BxDb9AvBxAv20x*|x*Av25Bx4+pNZ,Rq-ewxrzDJHAn81|Av1Bx13Av8Bx8Av6+;15-;5|D>21FZAv38BxDb9AvBxAv20x*|x*Av25Bx3-b+mW>/Uyb-tKrHQLQyqg80|Av1Bx13Av3Bx13Av5+;16-;5|D>22Av17FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av5BxDb9AvBxAv20x*|x*Av25Bx4+j,|Dw+;!Hg-tMtHUZRvtkd79|Av1Bx13Av3Bx13Av5+;15-;6|D>21FZAv17FZD>12FZAv5BxDb9AvBxAv20x*|x*Av25Bx4+o,|DH+~ZEc-xDtIU)OAvkh79|Av1Bx13Av3Bx13Av5+;14-;15|FZD>13Av17D>14Av5BxDb9AvBxAv20x*|x*Av25Bx4+s(|DC+*&B-bxttFR$SDulk79|Av1Bx13Av8Bx8Av4+;14-;16|D>13FZAv17FZD>12FZAv5BxDb9AvBxAv20x*|x*Av25Bx4+uY_:)Ih-iqwKUXVErlm+b78|Av1Bx13Av8Bx8Av5+;12-;17|FZD>13Av17FZD>13Av5Bx12Av20x*|x*Av25Bx3-b+xS(;&Kn-frvKWXXBnlk79|Av1Bx13Av8Bx1DbBx5Av5+;12-;17|D>13FZAv9D>21FZAv39x*|x*Av25Bx4+uS)[ZIn-jvvGPY!wjlh79|Av1Bx13Av8Bx3Av11+;2-;+;1-;+;4-;17|FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av9D>22Av39x*|x*Av25Bx4+pQ]ZVGp-groFT[&ojkd79|Av1Bx13Av33+;1-;43|D>21FZAv39x*|x*Av25Bx4+gO&(LNu-cstER&QCjg80|Av1Bx13Av79D>22Av39x*|x*Av25Bx5+IVV$Ovd-tzzNVIKv1+b79|Av1Bx13Av79D>21FZAv39x*|x*Av25Bx4-b+qUZ.Uzb-tICIyyBugekmg76|Av1Bx13Av87FZD>13Av39x*|x*Av25Bx5+kA:{;Hb-xVIjfoxxuflqun10b1+b62|Av1Bx13Av87D>13FZAv39x*|x*Av25Bx5+hp*>*Nk-uML+b-cmvwEimsxxn4b+b1jqj-cnpeb+b1-b+b1-b3+b49|Av1Bx13Av87FZD>13Av39x*|x*Av25Bx5+dj/|DL+~Ql-qFI+d1-lqwHnmtyCxg1+egc-c+eswl-cpune+e1-e+eeik1-llle47|Av103D>13FZAv39x*|x*Av25Bx6+g)|Dq+#Rq-kAt+dd-imwErntvyArb+nlgdFs1-f+g-hwy+bc1dlkrqi-yKDoe46|Av103FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av5Bx12Av20x*|x*Av25Bx7+K>,Qr-jr1+gfb-mwyjjuqtJx+sOi-et+Pg-kq+ve-DL+hc1iquHhf-EXOuk46|Av124BxAv10BxAv20x*|x*Av25Bx7+l!&Lt-cg+opnb-jvrciqqsKA+zY-blH+Ad-hg+uh-BM+kd1jlHFe-fzUMxm+b45|Av124BxDb9AvBxAv20x*|x*Av25Bx8+zMEtfgAxnc-ipjfjnpsIx+qz-emxc+emlg1-tv+ii1ciDyc-jrDBuk46|Av16Bx8Av30+cb-d19+ed-de42|BxDb9AvBxAv20x*|x*Av25Bx8+dxwrmnzxoc-g1iknjpxArd1f+d-cg1+lj-cig+chh1-c+honl1-qwvoe46|Av16Bx8Av30+fb-g18+fle-elf41|BxDb9AvBxAv20x*|x*Av25Bx9+gpqliqwnji1-ggmpovvjgf+bc-cge1b1+begcd1-d+deik1-kmle47|Av16Bx8Av29+deb-gc17+inf-emk41|BxDb9AvBxAv20x*|x*Av25Bx10+ghfcivvoibb-fmssslcge1b+b8-b+b1-b+b1-b3+b49|Av11Bx13Av27+decb-ded17+fmj1-kq41|BxDb9AvBxAv20x*|x*Av25Bx11+dedbgrnkhb-flqunb+b73|Av11Bx13Av27+lc-cecf19+jlc-hmd40|BxDb9AvBxAv20x*|x*Av25Bx14-b+bdllgb-ekmg76|Av11Bx13Av26+hfc-fib21+id-dhb40|BxDb9AvBxAv20x*|x*Av31BxDb1Bx10-b1+b79|Av16Bx8Av26+bh-bh25+b-b41|BxDb9AvBxAv20x*|x*Av31BxDb1Bx92Av16Bx8Av72FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av10BxDb9AvBxAv20x*|x*Av31BxDb1Bx92Av16Bx1DbBx5Av72FZD>12FZAv10BxDb9AvBxAv20x*|x*Av31BxDb1Bx92Av16Bx3Av20+emf-fme51|D>14Av10Bx12Av20x*|x*Av31BxDb1Bx92Av41+qtk-dpAb50|FZD>12FZAv44x*|x*Av31BxDb1Bx92Av41+Axl-dqBo50|FZD>13Av44x*|x*Av29Bx2Db1Bx92Av41+Bxm-dqAr42|D>21FZAv44x*|x*Av29BxDbBxDbBx91Av43+qxl-cpzi42|D>22Av44x*|x*Av29BxDbBxE&Bx91Av2Bx13Av27+rk-bgkk42|D>21FZAv44x*|x*Av29BxDb1E&1Bx89Av3Bx13Av29+pw-lA42|D>22Av44x*|x*Av29BxDbBxE&DbBx88Av4Bx13Av29+pAc-Lg41|D>21FZAv44x*|x*Av29BxDbBx1DbBx88Av4Bx13Av83FZD>13Av44x*|x*Av29BxDb11Bx80Av4Bx13Av83D>13FZAv44x*|x*Av32Bx90Av4Bx13Av83FZD>13Av44x*|x*Av42Bx19Av48Bx10Av5Bx13Av83D>13FZAv44x*|x*Av42Bx19Av65Bx13Av40+h-cf40|FZ1D>FZD>FZD>FZD>FZD>FZD>FZD>Av44x*|x*Av98BxAv28Bx13Av38+gul-core98|x*|x*Av95Bx6Av25Bx13Av38+xxqd-nBz17+di-cj58|Db8Av9x*|x*Av94Bx8Av24Bx13Av38+DDujJv-M|AF-k15+lhb-kj57|Db8Av9x*|x*Av91BxAvBx10Av23Bx13Av38+xHAE|D,F)-:|B]Av15+kj1-jk52|Bx4Db8Av9x*|x*Av89Bx15Av22Bx13Av38+fHF|CwGoI>HkCZAJ-o14+bj-bib52|Bx3+..8|Av9x*|x*Av85Bx19Av22Bx13Av39+hU|D*IKJNGqCBAv72Bx3+..8|Av9x*|x*Av48+d1-d34|Bx19Av22Bx13Av39+N|DnHgIPG)DcBwAv50Bx5Av15Bx3+..8|Av9x*|x*Av45+d7-d31|Bx20Av75C#G{IKF/C/A^-$50|Bx5Av2BxAv12Bx4Db8Av9x*|x*Av25+d1-d8+d-d6+d9-d30|Bx19Av76DIGC-K|B&Av43Bx1Av6Bx5Av2BxAv16BxDb8Av9x*|x*Av22+d7-d2+d6-d2+d11-d29|Bx19Av76BX+^|BUAv43Bx4Av1BxAv1Bx6AvBx5Av12BxDb8Av9x*|x*Av19+d11-d+d8-d+d13-d32|Bx15Av33Bx9Av80Bx6Av2Bx12Av32x*|x*Av18+d37-d34|Bx12Av33Bx11Av47+n-n29|Bx8AvBx13Av32x*|x*Av17+d38-d37|Bx8Av33Bx13Av43+n6-n26|Bx23Av32x*|x*Av16+d40-d37|BxAvBx4Av33Bx15Av41+n8-n24|Bx24Av32x*|x*Av15+d40-d41|BxAv36Bx15Av38+n12-n23|Bx25Av31x*|x*Av13+d42-d79|Bx15Av37+n14-n21|Bx26Av31x*|x*Av12+d45-d77|Bx15Av36+n15-n20|Bx6Av1Bx18Av31x*|x*Av11+d47-d76|Bx15Av33+n18-n21|BxAvBxAvBxAv3Bx17Av12Db8Av9x*|x*Av10+d49-d53|D{B;+I-x|A=-M16|Bx15Av10+L5-L+L-L13+n20-n18|Bx3Av5Bx18Av12Db8Av9x*|x*Av10+d50-d49+;<|DTFEHbE)-l|DBBt->15|Bx15Av8+L11-L10+n20-n18|Bx5AvBxAvBx20Av7Bx4Db8Av9x*|x*Av9+d51-d48+;-c|CqEgGsIsGp+k-(|DXB]Av14Bx15Av7+L13-L8+n21-n19|Bx28Av7Bx3+..8|Av9x*|x*Av9+d51-d47+;2}|D#GlIoJQHi-q|FJD~CtAN-s12|Bx15Av7+L13-L8+n21-n18|Bx24AvBx2Av8Bx3+..8|Av9x*|x*Av10+d51-d24+zyqO)J-jW]]x10+;3H|DaFdG*IzJZ+p|GkFjD[CRBs-<11|Bx15Av6+L15-L7+n20-n20|Bx13AvBx2AvBx3Av13Bx3+..8|Av9x*|x*Av11+d49-d22+Y):!FDJ[|IwFv-B|G;D/C,BLAv8+;4V|DrEQF(Hv+,I-lJ|EG-.|Cy-X|AR-w8|Bx15Av7+L13-L7+n20-n23|Bx8Av7Bx4Av12Bx4Db8Av9x*|x*Av12+d48-d20|CxEh+:jke|IA+ItO-m!+m-h{|G)FFB>Av7+;5C-Ge|DgFVG<+KUH-J|D#-[|B,AE-j8|Bx13Av8+L13-L8+n18-n25|Bx7Av7Bx5Av15BxDb8Av9x*|x*Av12+d49-d18|C$FtHu+,|K<-(>O+x-b+r-wS+[d-&|HHGsE:A~-V5+;7-;2+S|D=FZHi+_-fx$|CDA,-Q9|Bx11Av10+L11-L9+n15-n28|Bx8Av5Bx8Av13BxDb8Av9x*|x*Av11+d49-d18+M|EtG{I_MQ-H|KRIYHX-erhvy+/s-tS,|E)C_Av6+;6-;4|DGFpGy+Jl-O|FwAS-x10|Bx9Av13+L5-L+L-L11+n14-n30|Bx6Av6Bx8Av33x*|x*Av12+d48-d18+=|EGKcLR+D-/|I/GSFE-GHzl+dQVGc-Q|D/CqA<-Z5+;6-lZ3+<|C}Es+?w-v,|C*Av55+n10-n33|Bx6Av6Bx8Av33x*|x*Av12+d49-d17+s|GpIPJW-i|InF,D&C!-LDvgc+B|C;+_u-F|COBz-HU5+;6-fjQg1+A(=?D-jX|Av57+n8-n35|Bx4Av7Bx8Av33x*|x*Av12+d49-d17|CzEjF~+.-M|ENCyBg-p+b4fIJh-pLD1U6+;6-fgb+bgfjlc-clj;57+n6-n38|BxAv10Bx6Av34x*|x*Av13+d48-d16+Uy_*v-L}(o9b+b4-U6+;13-b+b2-;60+n-n53|Bx6Av34x*|x*Av14+d48-d14+U3-bb+bb16-U8+;15-;117|Bx4Av35x*|x*Av14+d41-d+d1-d+d1-d14+U24-U11+;12-;119|BxAv37x*|x*Av13+d39-d23+U24-U13+;10-;139|Db8Av9x*|x*Av14+d37-d24+U23-U15+;8-;140|Db8Av9x*|x*Av14+d36-d24+U23-U16+;7-;76+p-p22|Bx4Av30Bx4Db8Av9x*|x*Av14+d35-d26+U21-U18+;5-;75+p4-p15|Bx10Av29Bx3+..8|Av9x*|x*Av15+d34-d26+U16-U+U-U24+;1-;74+p7-p14|Bx11Av28Bx3+..8|Av9x*|x*Av16+d32-d27+U13-U51+r-r18+L5-L+L-L25+p8-p9|Bx8AvBx8Av26Bx3+..8|Av9x*|x*Av16+d31-d29+U11-U50+r4-r14+L11-L12+p-p8+p10-p7|Bx8Av2Bx9Av24Bx4Db8Av9x*|x*Av17+d30-d30+U9-U50+r6-r12+L13-L9+p4-p6+p9-p7|Bx8Av4Bx16Av20BxDb8Av9x*|x*Av17+d30-d31+U7-U51+r6-r12+L13-L8+p6-p4+p10-p7|Bx8Av4Bx16Av20BxDb8Av9x*|x*Av17+d29-d35+U1-U43+I-I8+r8-r10+L15-L7+p7-p3+p9-p8|Bx9Av2Bx17Av40x*|x*Av18+d8-d+d18-d78+nv4-I7+r7-r11+L13-L7+p8-p2+p9-p9|Bx8Av4Bx27Av29x*|x*Av18+d5-d6+d14-d78+nv6-I5+r9-r10+L13-L8+p8-p1+p8-p10|Bx9Av3Bx17+^4|DS2Bx1Av29x*|x*Av18+d1-d+d1-d8+d13-d54|Bx8Av12+I9-I6+r8-r11+L11-L9+p19-p10|Bx10Av4Bx15+^4|DS2Bx1Av29x*|x*Av33+d9-d57|Bx8Av9+I13-I5+r9-r12+L5-L+L-L12+p17-p11|Bx10Av5Bx14+^4|DS2Bx1Av29x*|x*Av34+d7-d58|Bx8Av6+I15-I7+r9-r32+p16-p12|Bx11AvBxAv2Bx14+^4|DS2Bx1Av29x*|x*Av34+d2-d+d2-d59|Bx8Av4+I17-I8+r8-r33+p14-p13|Bx12Av3Bx14+^4|DS2Bx1Av29x*|x*Av101Bx8Av3+I17-I10+r8-r33+p12-p14|Bx11Av3Bx25Av10Db8Av9x*|x*Av101Bx8Av3+I17-I10+r8-r34+p11-p14|Bx12Av2Bx14Av21Db8Av9x*|x*Av101Bx8Av2+I17-I11+r8-r33+p11-p15|Bx13AvBx15Av16Bx4Db8Av9x*|x*Av101Bx8Av3+I12-I+ou1-I11+r8-r32+p13-p13|Bx31Av16Bx3+..8|Av9x*|x*Av101Bx8Av3+I7-I1+I-I3+D-D12+r8-r31+p13-p15|Bx30Av16Bx3+..8|Av9x*|x*Av78+d8-d7|Bx10Av8+I6-I6+x-x11+r8-r32+p13-p14|Bx1DbBx28Av16Bx3+..8|Av9x*|x*Av78+d8-d7|Bx10Av10+I4-I19+r8-r31+p13-p16|Bx1DbBx27Av16Bx4Db8Av9x*|x*Av70+d4-d2+d8-d7|Bx10Av13+I1-Ai17+r8-r31+p15-p16|Bx29Av20BxDb8Av9x*|x*Av70+d4-d2+d8-d13|Bx4Av34+r7-r31+p17-p17|Bx27Av20BxDb8Av9x*|x*Av70+d4-d2+d8-d13|Bx4Av33+r8-r13+L5-L+L-L9+p17-p17|Bx21Av46x*|x*Av70+d4-d2+d8-d52+r8-r11+L11-L6+p9-p+p8-p18|Bx18Av47x*|x*Av70+d4-d2+d8-d32+I1-Ai17+r6-r11+L13-L6+p7-p1+p10-p17|Bx17Av47x*|x*Av70+d4-d2+d8-d29+I4-I18+r6-r11+L13-L6+p7-p2+p10-p17|Bx16Av47x*|x*Av70+d4-d2+d8-d27+I6-I6+x-x11+r4-r11+L15-L6+p5-p3+p10-p18|Bx15Av47x*|x*Av70+d4-d2+d8-d26+I7-I1+I-I3+D-D13+r-r14+L13-L9+p1-p6+p10-p18|Bx14Av47x*|x*Av6Bx39Av8+d31-d26+I12-I+ou1-I28+L13-L19+p8-p82|x*|x*Av6Bx39Av8+d31-d25+I17-I29+L11-L21+p7-p63|Db8Av9x*|x*Av6Bx39Av8+d31-d26+I17-I30+L5-L+L-L25+p4-p64|Db8Av9x*|x*Av6Bx39Av8+d31-d26+I17-I66+p-p61|Bx4Db8Av9x*|x*Av6Bx39Av8+d31-d27+I17-I128|Bx3+..8|Av9x*|x*Av6Bx39Av8+d31-d29+I15-I128|Bx3+..8|Av9x*|x*Av6Bx39Av8+d31-d32+I13-I127|Bx3+..8|Av9x*|x*Av6Bx39Av18+d21-d35+I9-I128|Bx4Db8Av9x*|x*Av6Bx39Av18+d21-d37+nv6-I132|BxDb8Av9x*|x*Av6Bx39Av18+d5-d54+nv4-I12|Bx8Av111BxDb8Av9x*|x*Av6Bx39Av18+d5-d57+I-I14|Bx8Av131x*|x*Av6Bx39Av18+d5-d73|Bx8Av131x*|x*Av6Bx39Av18+d6-d72|Bx8Av131x*|x*Av6Bx39Av18+d6-d72|Bx8Av131x*|x*Av6Bx39Av18+d6-d72|Bx8Av131x*|x*Av6Bx39Av18+d6-d72|Bx8Av131x*|x*Av6Bx34AvBx3Av15BxAv1+d6-d72|Bx8Av131x*|x*Av6Bx31Av6BxAv15BxAv1+d6-d72|Bx8Av131x*|x*Av6Bx30Av24Bx2D(5Ay-d66|Bx10Av135x*|x*Av6Bx29Av28+d6-d66|Bx10Av135x*|x*Av6Bx28Av29+d6-d66|Bx10Av83Bx21Av29x*|x*Av6Bx27Av110Bx4Av83Bx21Av29x*|x*Av6Bx24Av1BxAv110Bx4Av83Bx21Av29x*|x*Av6Bx21Av205Bx21Av29x*|x*Av6Bx20Av206Bx21Av29x*|x*Av6Bx19Av207Bx21Av29x*|x*Av6Bx18Av140Bx6Av2Bx12Av2Bx12Av28Bx21Av29x*|x*Av6Bx18Av140BxAvBxAvBxAvBxAv2BxAvBxAvBxAvBxAvBxAvBxAvBxAv2BxAvBxAvBxAvBxAvBxAvBxAvBxAv28Bx21Av29x*|x*Av6Bx18Av140Bx6Av2Bx12Av2Bx12Av28Bx21Av29x*|x*Av6Bx17Av141Bx41Av25Bx21Av29x*|x*Av6Bx18Av140Bx44Av22Bx21Av29x*|x*Av6Bx18Av140Bx44Av22Bx21Av29x*|x*Av6Bx16Av48+f-f92|Bx44Av22Bx21Av29x*|x*Av6Bx15Av47+ihd-dp91|Bx44Av22Bx21Av29x*|x*Av6Bx14Av46+cnd3-ik90|Bx41Av25Bx21Av29x*|x*Av6Bx13Av46+ihd4-bne89|Bx6Av2Bx12Av2Bx12Av28Bx21Av29x*|x*Av6Bx13Av43+fdhd7-dih37+v-v49|BxAvBxAvBxAvBxAv2BxAvBxAvBxAvBxAvBxAvBxAvBxAv2BxAvBxAvBxAvBxAvBxAvBxAvBxAv28Bx21Av29x*|x*Av6Bx13Av39+mdc1b11-bb4bcn26+v7-v46|Bx6Av2Bx12Av2Bx12Av28Bx21Av29x*|x*Av6Bx12Av39+kh1b20-eo22+q-gb+bb-bb+bgf3-v113|Bx21Av29x*|x*Av6Bx13Av38+odb21-gm19+v1-fjh6+hjf3-v112|Bx21Av29x*|x*Av6Bx12Av38+jhbb20-ben18+v-fgk9+kl4-v111|Bx21Av29x*|x*Av6Bx13Av36+hhd1b20-bdo17+v-fjh10+jm6-v109|Bx21Av29x*|x*Av6Bx13Av35+ckebb21-ben16+v1-lk11+kl7-v108|Bx21Av29x*|x*Av6Bx13Av35+cjecb21-bfm16+v1-v11+hjf8-v107|Bx21Av29x*|x*Av6Bx14Av35+ekd1b20-ben16+v1-lk5+kb-bb+bgf10-v158|x*|x*Av6Bx15Av35+kgbb20-bfm15+v2-fjh2+hjf17-v157|x*|x*Av6Bx16Av35+mec20-bgl15+v3-fgb+bgf18-v157|x*|x*Av6Bx16Av35+cmd1b12-b6gl14+v11-fgge+eggf9-v157|x*|x*Av6Bx15Av37+ne3b9-b7ij14+v5-fgb+bg1-jh4+hjf9-v156|x*|x*Av6Bx16Av36+meb3b6-b2b4+b-bhj14+v4-fjh2+h-cf6+kl8-v157|x*|x*Av6Bx16Av36+jfb-b+b1bbb2-c10bjg13+v5-lk12+jm8-v157|x*|x*Av6Bx16Av37+bb-b+ceff1b-c9bcej15+v4-mj12+kl8-v157|x*|x*Av6Bx17Av42+od-b3bb1+b1-bbgh17+v4-lk11+hjf7-v158|x*|x*Av67+dnb-b1dhg+bh1-i20+v4-fjh2+hj-q+k-k1+eggf7-v159|x*|x*Av68+mb1-dic26+v4-fgb+bgf2-v1+v-v1+v6-v160|x*|x*Av101+v9-v9+v-v163|x*|x*Av102+v6-v176|x*|x*Av105+v-v179|x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av286x*|x*Av48BxAv236x*|x*Av286x*|x*Av286x*|x*Av286x*|x*288"
    local SUBFOLDER                         = "PrecomputedHeightMap"
    --Where to store data when exporting height map.
    local STORE_CLIFF_DATA                  = true
    --If set to false, GetTerrainZ will be less accurate around cliffs, but slightly faster.
    local STORE_WATER_DATA                  = true
    --Set to true if you have water cliffs and have STORE_CLIFF_DATA enabled.
    local WRITE_HEIGHT_MAP                  = false
    --Write height map to file?
    local VALIDATE_HEIGHT_MAP               = true
    --Check if height map read from string is accurate.
    local VISUALIZE_HEIGHT_MAP              = false
    --Create a special effect at each grid point to double-check if the height map is correct.

    --=============================================================================================================================================================

    local heightMap                         = {}        ---@type table[]
    local terrainHasCliffs                  = {}        ---@type table[]
    local terrainCliffLevel                 = {}        ---@type table[]
    local terrainHasWater                   = {}        ---@type table[]
    local moveableLoc                       = nil       ---@type location

    local MINIMUM_Z                         = -2048     ---@type number
    local CLIFF_HEIGHT                      = 128       ---@type number

    local worldMinX
    local worldMinY
    local worldMaxX
    local worldMaxY

    local iMax
    local jMax

    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!$&()[]=?:;,._#*~/{}<>^"
    local NUMBER_OF_CHARS = string.len(chars)

    ---@param x number
    ---@param y number
    ---@return number
    function GetLocZ(x, y)
        MoveLocation(moveableLoc, x, y)
        return GetLocationZ(moveableLoc)
    end
	
	GetTerrainZ = GetLocZ

    ---@param whichUnit unit
    ---@return number
    function GetUnitZ(whichUnit)
        return GetLocZ(GetUnitX(whichUnit), GetUnitY(whichUnit)) + GetUnitFlyHeight(whichUnit)
    end

    ---@param whichUnit unit
    ---@return number, number, number
    function GetUnitCoordinates(whichUnit)
        local x = GetUnitX(whichUnit)
        local y = GetUnitY(whichUnit)
        return x, y, GetLocZ(x, y) + GetUnitFlyHeight(whichUnit)
    end

    local function OverwriteHeightFunctions()
    	---@param x number
		---@param y number
		---@return number
        GetLocZ = function(x, y)
            local rx = (x - worldMinX)*0.0078125 + 1
            local ry = (y - worldMinY)*0.0078125 + 1
            local i = rx // 1
            local j = ry // 1
            rx = rx - i
            ry = ry - j
            if i < 1 then
                i = 1
                rx = 0
            elseif i > iMax then
                i = iMax
                rx = 1
            end
            if j < 1 then
                j = 1
                ry = 0
            elseif j > jMax then
                j = jMax
                ry = 1
            end

            local heightMapI = heightMap[i]
            local heightMapIplus1 = heightMap[i+1]
            return (1 - ry)*((1 - rx)*heightMapI[j] + rx*heightMapIplus1[j]) + ry*((1 - rx)*heightMapI[j+1] + rx*heightMapIplus1[j+1])
        end

        if STORE_CLIFF_DATA then
            ---@param x number
            ---@param y number
            ---@return number
            GetTerrainZ = function(x, y)
                local rx = (x - worldMinX)*0.0078125 + 1
                local ry = (y - worldMinY)*0.0078125 + 1
                local i = rx // 1
                local j = ry // 1
                rx = rx - i
                ry = ry - j
                if i < 1 then
                    i = 1
                    rx = 0
                elseif i > iMax then
                    i = iMax
                    rx = 1
                end
                if j < 1 then
                    j = 1
                    ry = 0
                elseif j > jMax then
                    j = jMax
                    ry = 1
                end

                if terrainHasCliffs[i][j] then
                    if rx < 0.5 then
                        if ry < 0.5 then
                            if STORE_WATER_DATA and terrainHasWater[i][j] then
                                return heightMap[i][j]
                            else
                                return (1 - rx - ry)*heightMap[i][j] + (rx*(heightMap[i+1][j] - CLIFF_HEIGHT*(terrainCliffLevel[i+1][j] - terrainCliffLevel[i][j])) + ry*(heightMap[i][j+1] - CLIFF_HEIGHT*(terrainCliffLevel[i][j+1] - terrainCliffLevel[i][j])))
                            end
                        elseif STORE_WATER_DATA and terrainHasWater[i][j] then
                            return heightMap[i][j+1]
                        elseif rx + ry > 1 then
                            return (rx + ry - 1)*(heightMap[i+1][j+1] - CLIFF_HEIGHT*(terrainCliffLevel[i+1][j+1] - terrainCliffLevel[i][j+1])) + ((1 - rx)*heightMap[i][j+1] + (1 - ry)*(heightMap[i+1][j] - CLIFF_HEIGHT*(terrainCliffLevel[i+1][j] - terrainCliffLevel[i][j+1])))
                        else
                            return (1 - rx - ry)*(heightMap[i][j] - CLIFF_HEIGHT*(terrainCliffLevel[i][j] - terrainCliffLevel[i][j+1])) + (rx*(heightMap[i+1][j] - CLIFF_HEIGHT*(terrainCliffLevel[i+1][j] - terrainCliffLevel[i][j+1])) + ry*heightMap[i][j+1])
                        end
                    elseif ry < 0.5 then
                        if STORE_WATER_DATA and terrainHasWater[i][j] then
                            return heightMap[i+1][j]
                        elseif rx + ry > 1 then
                            return (rx + ry - 1)*(heightMap[i+1][j+1] - CLIFF_HEIGHT*(terrainCliffLevel[i+1][j+1] - terrainCliffLevel[i+1][j])) + ((1 - rx)*(heightMap[i][j+1] - CLIFF_HEIGHT*(terrainCliffLevel[i][j+1] - terrainCliffLevel[i+1][j])) + (1 - ry)*heightMap[i+1][j])
                        else
                            return (1 - rx - ry)*(heightMap[i][j] - CLIFF_HEIGHT*(terrainCliffLevel[i][j] - terrainCliffLevel[i+1][j])) + (rx*heightMap[i+1][j] + ry*(heightMap[i][j+1] - CLIFF_HEIGHT*(terrainCliffLevel[i][j+1] - terrainCliffLevel[i+1][j])))
                        end
                    elseif STORE_WATER_DATA and terrainHasWater[i][j] then
                        return heightMap[i+1][j+1]
                    else
                        return (rx + ry - 1)*heightMap[i+1][j+1] + ((1 - rx)*(heightMap[i][j+1] - CLIFF_HEIGHT*(terrainCliffLevel[i][j+1] - terrainCliffLevel[i+1][j+1])) + (1 - ry)*(heightMap[i+1][j] - CLIFF_HEIGHT*(terrainCliffLevel[i+1][j] - terrainCliffLevel[i+1][j+1])))
                    end
                else
                    if rx + ry > 1 then --In top-right triangle
                        local heightMapIplus1 = heightMap[i+1]
                        return (rx + ry - 1)*heightMapIplus1[j+1] + ((1 - rx)*heightMap[i][j+1] + (1 - ry)*heightMapIplus1[j])
                    else
                        local heightMapI = heightMap[i]
                        return (1 - rx - ry)*heightMapI[j] + (rx*heightMap[i+1][j] + ry*heightMapI[j+1])
                    end
                end
            end
        else
            ---@param x number
            ---@param y number
            ---@return number
            GetTerrainZ = function(x, y)
                local rx = (x - worldMinX)*0.0078125 + 1
                local ry = (y - worldMinY)*0.0078125 + 1
                local i = rx // 1
                local j = ry // 1
                rx = rx - i
                ry = ry - j
                if i < 1 then
                    i = 1
                    rx = 0
                elseif i > iMax then
                    i = iMax
                    rx = 1
                end
                if j < 1 then
                    j = 1
                    ry = 0
                elseif j > jMax then
                    j = jMax
                    ry = 1
                end

                if rx + ry > 1 then --In top-right triangle
                    local heightMapIplus1 = heightMap[i+1]
                    return (rx + ry - 1)*heightMapIplus1[j+1] + ((1 - rx)*heightMap[i][j+1] + (1 - ry)*heightMapIplus1[j])
                else
                    local heightMapI = heightMap[i]
                    return (1 - rx - ry)*heightMapI[j] + (rx*heightMap[i+1][j] + ry*heightMapI[j+1])
                end
            end
        end
    end

    local function CreateHeightMap()
        local xMin = (worldMinX // 128)*128
        local yMin = (worldMinY // 128)*128
        local xMax = (worldMaxX // 128)*128 + 1
        local yMax = (worldMaxY // 128)*128 + 1

        local x = xMin
        local y
        local i = 1
        local j
        while x <= xMax do
            heightMap[i] = {}
            if STORE_CLIFF_DATA then
                terrainHasCliffs[i] = {}
                terrainCliffLevel[i] = {}
                if STORE_WATER_DATA then
                    terrainHasWater[i] = {}
                end
            end
            y = yMin
            j = 1
            while y <= yMax do
                heightMap[i][j] = GetLocZ(x,y)
                if VISUALIZE_HEIGHT_MAP then
                    japi.EXSetEffectZ(AddSpecialEffect("Doodads\\Cinematic\\GlowingRunes\\GlowingRunes0", x, y), heightMap[i][j] - 40)
                end
                if STORE_CLIFF_DATA then
                    local level1 = GetTerrainCliffLevel(x, y)
                    local level2 = GetTerrainCliffLevel(x, y + 128)
                    local level3 = GetTerrainCliffLevel(x + 128, y)
                    local level4 = GetTerrainCliffLevel(x + 128, y + 128)
                    if level1 ~= level2 or level1 ~= level3 or level1 ~= level4 then
                        terrainHasCliffs[i][j] = true
                    end
                    terrainCliffLevel[i][j] = level1
                    if STORE_WATER_DATA then
                        terrainHasWater[i][j] = not IsTerrainPathable(x, y, PATHING_TYPE_FLOATABILITY)
                        or not IsTerrainPathable(x, y + 128, PATHING_TYPE_FLOATABILITY)
                        or not IsTerrainPathable(x + 128, y, PATHING_TYPE_FLOATABILITY)
                        or not IsTerrainPathable(x + 128, y + 128, PATHING_TYPE_FLOATABILITY)
                    end
                end
                j = j + 1
                y = y + 128
            end
            i = i + 1
            x = x + 128
        end

        iMax = i - 2
        jMax = j - 2
    end

    local function ValidateHeightMap()
        local xMin = (worldMinX // 128)*128
        local yMin = (worldMinY // 128)*128
        local xMax = (worldMaxX // 128)*128 + 1
        local yMax = (worldMaxY // 128)*128 + 1

        local numOutdated = 0

        local x = xMin
        local y
        local i = 1
        local j
        while x <= xMax do
            y = yMin
            j = 1
            while y <= yMax do
                if heightMap[i][j] then
                    if VISUALIZE_HEIGHT_MAP then
                        japi.EXSetEffectZ(AddSpecialEffect("Doodads\\Cinematic\\GlowingRunes\\GlowingRunes0", x, y), heightMap[i][j] - 40)
                    end
                    if bj_isSinglePlayer and math.abs(heightMap[i][j] - GetLocZ(x, y)) > 1 then
                        numOutdated = numOutdated + 1
                    end
                else
                    print("Height Map nil at x = " .. x .. ", y = " .. y)
                end
                j = j + 1
                y = y + 128
            end
            i = i + 1
            x = x + 128
        end
        
        if numOutdated > 0 then
            print("|cffff0000Warning:|r Height Map is outdated at " .. numOutdated .. " locations...")
        end
    end

    local function ReadHeightMap()
        local charPos = 0
        local numRepetitions = 0
        local charValues = {}
    
        for i = 1, NUMBER_OF_CHARS do
            charValues[string.sub(chars, i, i)] = i - 1
        end
    
        local firstChar = nil
    
        local PLUS = 0
        local MINUS = 1
        local ABS = 2
        local segmentType = ABS
    
        for i = 1, #heightMap do
            for j = 1, #heightMap[i] do
                if numRepetitions > 0 then
                    heightMap[i][j] = heightMap[i][j-1]
                    numRepetitions = numRepetitions - 1
                else
                    local valueDetermined = false
                    while not valueDetermined do
                        charPos = charPos + 1
                        local char = string.sub(HeightMapCode, charPos, charPos)
                        if char == "+" then
                            segmentType = PLUS
                            charPos = charPos + 1
                            char = string.sub(HeightMapCode, charPos, charPos)
                        elseif char == "-" then
                            segmentType = MINUS
                            charPos = charPos + 1
                            char = string.sub(HeightMapCode, charPos, charPos)
                        elseif char == "|" then
                            segmentType = ABS
                            charPos = charPos + 1
                            char = string.sub(HeightMapCode, charPos, charPos)
                        end
                        if tonumber(char) then
                            local k = 0
                            while tonumber(string.sub(HeightMapCode, charPos + k + 1, charPos + k + 1)) do
                                k = k + 1
                            end
                            numRepetitions = tonumber(string.sub(HeightMapCode, charPos, charPos + k)) - 1
                            charPos = charPos + k
                            valueDetermined = true
                            heightMap[i][j] = heightMap[i][j-1]
                        else
                            if segmentType == PLUS then
                                heightMap[i][j] = heightMap[i][j-1] + charValues[char]
                                valueDetermined = true
                            elseif segmentType == MINUS then
                                heightMap[i][j] = heightMap[i][j-1] - charValues[char]
                                valueDetermined = true
                            elseif firstChar then
                                if charValues[firstChar] and charValues[char] then
                                    heightMap[i][j] = charValues[firstChar]*NUMBER_OF_CHARS + charValues[char] + MINIMUM_Z
                                else
                                    heightMap[i][j] = 0
                                end
                                firstChar = nil
                                valueDetermined = true
                            else
                                firstChar = char
                            end
                        end
                    end
                end
            end
        end
        HeightMapCode = nil
    end

    local function WriteHeightMap(subfolder)
    
        local numRepetitions = 0
        local firstChar
        local secondChar
        local stringLength = 0
        local lastValue = 0
    
        local PLUS = 0
        local MINUS = 1
        local ABS = 2
        local segmentType = ABS
        local preloadString = {'HeightMapCode = "'}
        local su = {}
        for i = 1, #heightMap do
            for j = 1, #heightMap[i] do
                if j > 1 then
                    local diff = (heightMap[i][j] - lastValue)//1
                    if diff == 0 then
                        numRepetitions = numRepetitions + 1
                    else
                        if numRepetitions > 0 then
                            table.insert(preloadString, numRepetitions)
                        end
                        numRepetitions = 0

                        if diff > 0 and diff < NUMBER_OF_CHARS then
                            if segmentType ~= PLUS then
                                segmentType = PLUS
                                table.insert(preloadString, "+")
                            end
                        elseif diff < 0 and diff > -NUMBER_OF_CHARS then
                            if segmentType ~= MINUS then
                                segmentType = MINUS
                                table.insert(preloadString, "-")
                            end
                        else
                            if segmentType ~= ABS then
                                segmentType = ABS
                                table.insert(preloadString, "|")
                            end
                        end
    
                        if segmentType == ABS then
                            firstChar = (heightMap[i][j] - MINIMUM_Z) // NUMBER_OF_CHARS + 1
                            secondChar = heightMap[i][j]//1 - MINIMUM_Z - (heightMap[i][j]//1 - MINIMUM_Z)//NUMBER_OF_CHARS*NUMBER_OF_CHARS + 1
                            table.insert(preloadString, string.sub(chars, firstChar, firstChar) .. string.sub(chars, secondChar, secondChar))
                        elseif segmentType == PLUS then
                            firstChar = diff//1 + 1
                            table.insert(preloadString, string.sub(chars, firstChar, firstChar))
                        elseif segmentType == MINUS then
                            firstChar = -diff//1 + 1
                            table.insert(preloadString, string.sub(chars, firstChar, firstChar))
                        end
                    end
                else
                    if numRepetitions > 0 then
                        table.insert(preloadString, numRepetitions)
                    end
                    segmentType = ABS
                    table.insert(preloadString, "|")
                    numRepetitions = 0
                    firstChar = (heightMap[i][j] - MINIMUM_Z) // NUMBER_OF_CHARS + 1
                    secondChar = heightMap[i][j]//1 - MINIMUM_Z - (heightMap[i][j]//1 - MINIMUM_Z)//NUMBER_OF_CHARS*NUMBER_OF_CHARS + 1
                    table.insert(preloadString, string.sub(chars, firstChar, firstChar) .. string.sub(chars, secondChar, secondChar))
                end
    
                lastValue = heightMap[i][j]//1
    
                stringLength = stringLength + 1
                if stringLength == 100 then
                    table.insert(su,table.concat(preloadString))
                    stringLength = 0
                    for k, __ in ipairs(preloadString) do
                        preloadString[k] = nil
                    end
                end
            end
        end
    
        if numRepetitions > 0 then
            table.insert(preloadString, numRepetitions)
        end
        table.insert(preloadString, '"')
        table.insert(su,table.concat(preloadString))
        storm.save(util.mapPath(subfolder .. "\\heightMap.txt"), table.concat(su))
        print("Written Height Map to CustomMapData\\" .. subfolder .. "\\heightMap.txt")
    end

    local function InitHeightMap()
        local xMin = (worldMinX // 128)*128
        local yMin = (worldMinY // 128)*128
        local xMax = (worldMaxX // 128)*128 + 1
        local yMax = (worldMaxY // 128)*128 + 1

        local x = xMin
        local y
        local i = 1
        local j
        while x <= xMax do
            heightMap[i] = {}
            if STORE_CLIFF_DATA then
                terrainHasCliffs[i] = {}
                terrainCliffLevel[i] = {}
                if STORE_WATER_DATA then
                    terrainHasWater[i] = {}
                end
            end
            y = yMin
            j = 1
            while y <= yMax do
                heightMap[i][j] = 0
                if STORE_CLIFF_DATA then
                    local level1 = GetTerrainCliffLevel(x, y)
                    local level2 = GetTerrainCliffLevel(x, y + 128)
                    local level3 = GetTerrainCliffLevel(x + 128, y)
                    local level4 = GetTerrainCliffLevel(x + 128, y + 128)
                    if level1 ~= level2 or level1 ~= level3 or level1 ~= level4 then
                        terrainHasCliffs[i][j] = true
                    end
                    terrainCliffLevel[i][j] = level1
                    if STORE_WATER_DATA then
                        terrainHasWater[i][j] = not IsTerrainPathable(x, y, PATHING_TYPE_FLOATABILITY)
                        or not IsTerrainPathable(x, y + 128, PATHING_TYPE_FLOATABILITY)
                        or not IsTerrainPathable(x + 128, y, PATHING_TYPE_FLOATABILITY)
                        or not IsTerrainPathable(x + 128, y + 128, PATHING_TYPE_FLOATABILITY)
                    end
                end
                j = j + 1
                y = y + 128
            end
            i = i + 1
            x = x + 128
        end

        iMax = i - 2
        jMax = j - 2
    end
    table.insert(WorkAfterRequire, function()
        local worldBounds = GetWorldBounds()
        worldMinX = GetRectMinX(worldBounds)
        worldMinY = GetRectMinY(worldBounds)
        worldMaxX = GetRectMaxX(worldBounds)
        worldMaxY = GetRectMaxY(worldBounds)

        moveableLoc = Location(0, 0)

        if HeightMapCode then
            InitHeightMap()
			ReadHeightMap()
            if bj_isSinglePlayer and VALIDATE_HEIGHT_MAP then
                ValidateHeightMap()
            end
        else
            CreateHeightMap()
            if WRITE_HEIGHT_MAP then
                WriteHeightMap(SUBFOLDER)
            end
        end
        OverwriteHeightFunctions()
    end)
end