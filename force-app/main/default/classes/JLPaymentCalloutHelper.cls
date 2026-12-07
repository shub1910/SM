/*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 2.0 | October 08, 2025 | Komal Shitole  | Reversal changes added for credit memo
* 2.1 | October 09, 2025 | Komal Shitole  | Reversal changes added for debit memo
**/
public with sharing class JLPaymentCalloutHelper {
    
    public JLPaymentCalloutHelper() { }
    
    public static List<JournalLineWraper> payloadRecordList;
    
    //=====START INVOICE PUSH==================
    
    public static List<JournalLineWraper> InvoiceCalloutData(List<Invoice__c> InvoiceList){
        system.debug('InvoiceList>>'+InvoiceList);
        List<Exception__c> LogList= new List<Exception__c>();
        payloadRecordList = new List<JournalLineWraper>();
        for(Invoice__c obj: InvoiceList){
            try{
                JournalLineWraper  journalObj = new JournalLineWraper();
                
                String period = getPeritodStr(obj.GL_Date__c);
                String description = Period+'-'+ obj.Name__c;//+'-'+obj.Customer_Unit__r.Account__r.Account_Number__c;
                
                journalObj.RecordId = obj.id ;
                journalObj.sourcesystem = 'Salesforce' ;
                journalObj.ledger = 'SAMANA_DEV_LEDGER' ;
                journalObj.journalbatch = description;//Period+'-'+ obj.name+'-'+obj.Customer_Name__c;
                journalObj.batchdescription = description;//Period+'-'+ obj.name+'-'+obj.Customer_Name__c;
                journalObj.accountingperiod = Period;
                journalObj.glsource = 'Salesforce';
                journalObj.journalname = description;//Period+'-'+ obj.name+'-'+obj.Customer_Name__c;
                journalObj.journaldescription = description;//Period+'-'+ obj.name+'-'+obj.Customer_Name__c;
                journalObj.journalcategory = 'SF-Invoice';
                
                journalObj.currencyType = obj.Currency__c;
                journalObj.UserCurrencyConversionType = 'Corporate';
                journalObj.ConversionRate = '1.0'; // need to dicuss
                journalObj.CreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
                
                journalObj.InvoiceAmount = obj.Due_Amount_Inclusive_VAT__c;
                
                if(obj.GL_Date__c!=null)
                    journalObj.accountingdate = yyyymmddDateFormat(obj.GL_Date__c);//yyyymmddDateFormat(obj.Billing_Date__c);
                if(obj.Is_Migrated__c)
                    journalObj.MigratedFlag='Y';
                
                if(obj.Invoice_Items__r !=null && obj.Invoice_Items__r.size()>0){
                    journalObj.linedescription = obj.Invoice_Items__r[0].Description__c != null ? obj.Invoice_Items__r[0].Description__c : obj.Invoice_Items__r[0].Item_Type__c ;
                    journalObj.Lines = InvoiceCalloutLines(obj);
                }
                
                payloadRecordList.add(journalObj);
            } catch (System.StringException ex) {
                system.debug('ex>>' + ex.getMessage());
                LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
            } catch (Exception e) {
                system.debug('Unexpected error: ' + e.getMessage());
                LogList.add(Logger.createExceptionLog('Exception', e, 'Integration Exception', null));
            }
        }
        return payloadRecordList;
    }
    
    public static List<JournalLineWraperLine> InvoiceCalloutLines(Invoice__c obj){
        List<Invoice_Item__c> itemLst = obj.Invoice_Items__r;
        List<JournalLineWraperLine> lineList = new List<JournalLineWraperLine>();
        if(itemLst == null || itemLst.isEmpty()){
            return lineList;
        }
        for(Invoice_Item__c item : itemLst){
        JournalLineWraperLine line = new JournalLineWraperLine();
        line.ContextFlexField = 'Invoice';
        line.ATTRIBUTE1 = obj.Customer_Name__c;
        line.ATTRIBUTE2 = obj.Customer_Unit__r.Account__r.Account_Number__c;
        line.ATTRIBUTE3 = obj.Sales_Booking__r.Project__r.Project_Code__c;
        line.ATTRIBUTE4 = obj.Name;
        line.ATTRIBUTE5 = obj.Customer_Unit__r.Name;
        line.ATTRIBUTE6 = obj.Sales_Booking__r.Name; //what is booking contract?
        
        integer paymentTerm =   ((Date.valueOf(obj.CreatedDate)).daysBetween(obj.Invoice_Due_Date__c)) >0?(Date.valueOf(obj.CreatedDate)).daysBetween(obj.Invoice_Due_Date__c):0;
        line.ATTRIBUTE7 = String.valueOf(paymentTerm);//obj.Payment_Term__r.Name;
        
            if(obj.Tax_Classification_Code__c != null)
            line.ATTRIBUTE8 = obj.Tax_Classification_Code__c;//==null ?'AE_ZERO' :obj.Tax_Classification_Code__c;//'AE_STD_5%'; //Tax Classification Code?
            if( item.Transaction_Type__c != null)
                line.ATTRIBUTE9 = item.Transaction_Type__r.AR_Transaction_Type_Name__c;//Transaction_Type_Id__c;
        
        line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Invoice_Due_Date__c);
        line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.Invoice_Due_Date__c);
        line.AttributeDate3 = yyyymmddDateFormat(obj.GL_Date__c);
            decimal vat = item.VAT__c!=null?item.VAT__c:0;
            line.AttributeNumber2= String.valueOf((item.Due_Amount_Number__c+(item.Due_Amount_Number__c* vat/100)).setScale(2, RoundingMode.HALF_UP));
        
        lineList.add(line);
        }
        return lineList;
    }
    
    //=====END INVOICE PUSH==================
    
    //=====START DEBIT MEMO==================
    
    
    public static List<JournalLineWraper> DebitMemoCalloutData(List<Debit_Memo__c> DebitMemoList,String category){
        system.debug('DebitMemoList>>'+DebitMemoList);
        System.debug('RN inside DebitMemoCalloutData');
        payloadRecordList = new List<JournalLineWraper>();
        for(Debit_Memo__c obj: DebitMemoList){
            
            JournalLineWraper  journalObj = new JournalLineWraper();
            String period = category == 'Reversal' ? getPeritodStr((obj.Cancellation_GL_Date__c)): getPeritodStr((obj.GL_Date__c));//.date());//reversal changes added by Komal S V2.1
            //String description = Period+'-'+ obj.Name+'-'+ (obj.Customer_Unit__c!=null ?obj.Customer_Unit__r.Account__r.Account_Number__c:(obj.Invoice__c != null ? obj.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c : obj.EOI__r.Account__r.Account_Number__c));
            String description =  Period+'-'+ obj.Name+ (obj.Customer_Unit__c!=null &&obj.Customer_Unit__r.Account__c!=null? '-'+obj.Customer_Unit__r.Account__r.Account_Number__c:(obj.Invoice__c != null && obj.Invoice__r.Customer_Unit__r.Account__c!=null ? '-'+obj.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c : (obj.EOI__r.Account__c!=null?'-'+obj.EOI__r.Account__r.Account_Number__c:'')));
            
            journalObj.Version = category == 'Reversal' ?'1':'0'; //Added by Komal S
             if(category == 'Reversal') { //Added by Komal S
                journalObj.OldVersion ='0';
                journalObj.OldReferenceRecordId = obj.id;
            }
            journalObj.RecordId = obj.id ;
            journalObj.sourcesystem = 'Salesforce' ;
            journalObj.ledger = 'SAMANA_DEV_LEDGER' ;
            journalObj.journalbatch = description;
            journalObj.batchdescription = description;
            journalObj.accountingperiod = Period;
            journalObj.glsource = 'Salesforce';
            journalObj.journalname = description;
            journalObj.journaldescription = description;
            journalObj.journalcategory = 'SF-Debit Note';
            journalObj.currencyType = obj.Currency__c;
            journalObj.UserCurrencyConversionType = 'Corporate';
            journalObj.ConversionRate = '1.0';
            journalObj.CreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
            journalObj.InvoiceAmount =  category == 'Reversal' ? -obj.Debit_Memo_Amount_Project_Currency__c: obj.Debit_Memo_Amount_Project_Currency__c; //reversal changes added by Komal S V2.1
            journalObj.accountingdate = category == 'Reversal' ? yyyymmddDateFormat(obj.Cancellation_GL_Date__c) :yyyymmddDateFormat(obj.GL_Date__c);//yyyymmddDateFormat((obj.createdDate).date());//reversal changes added by Komal S V2.1
            if(String.isNotBlank(obj.Memo_Description__c)){
                journalObj.linedescription = obj.Memo_Description__c;
            }else{
                journalObj.linedescription = 'Line item for transaction';
            }
            
            if(obj.Is_Migrated__c)
                journalObj.MigratedFlag='Y';
            
            
            journalObj.Lines = DebitMemoCalloutLines(obj,category);
            
            payloadRecordList.add(journalObj);
        }
        
        return payloadRecordList;
    }
    
    public static List<JournalLineWraperLine> DebitMemoCalloutLines(Debit_Memo__c obj,String category){
        
        List<JournalLineWraperLine> lineList = new List<JournalLineWraperLine>();
        JournalLineWraperLine line = new JournalLineWraperLine();
        //line.ReconciliationReference=obj.Name;
        line.ContextFlexField = 'Invoice';
        
        if(obj.Customer_Unit__c!=null){//customer refund
            line.ATTRIBUTE1 = obj.Customer_Unit__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.Customer_Unit__r.Account__r.Account_Number__c;
            if(obj.Debit_Memo_Type__c != null && obj.Debit_Memo_Type__c == 'Fund Transfer' ) {
                line.ATTRIBUTE3 = obj.Case__c != null && obj.Case__r.New_Customer_Unit__c != null ? 
                                  obj.Case__r.New_Customer_Unit__r.Project__r.Project_Code__c : 
                                  obj.Credit_Memo__c != null && obj.Credit_Memo__r.Customer_Unit__r.Project__r.Project_Code__c != null ?
                                  obj.Credit_Memo__r.Customer_Unit__r.Project__r.Project_Code__c : '';          
            }
            else {
                line.ATTRIBUTE3 = obj.Customer_Unit__r.Project__r.Project_Code__c;
            }           
            line.ATTRIBUTE5 = obj.Customer_Unit__r.name;
            line.ATTRIBUTE6 = obj.Customer_Unit__r.Sales_Booking__r.Name ;
        }
        else if(obj.EOI__c!=null){
            line.ATTRIBUTE1 = obj.EOI__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.EOI__r.Account__r.Account_Number__c;
            line.ATTRIBUTE3 = obj.EOI__r.Project__r.Project_Code__c;
            line.ATTRIBUTE5 = obj.EOI__r.Name;
            line.ATTRIBUTE6 = obj.EOI__r.Name ;
        }
        else if(obj.Invoice__c!=null){
            line.ATTRIBUTE1 = obj.Invoice__r.Customer_Unit__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
            line.ATTRIBUTE3 = obj.Invoice__r.Customer_Unit__r.Project__r.Project_Code__c;
            line.ATTRIBUTE5 = obj.Invoice__r.Customer_Unit__r.name;
            line.ATTRIBUTE6 = obj.Invoice__r.Customer_Unit__r.Sales_Booking__r.Name ;
        }
        
        line.ATTRIBUTE4 = obj.Name;//obj.Invoice__r.Name__c;
        line.ATTRIBUTE7 = '0';//Payment_Term__r;
        line.ATTRIBUTE8 = 'AE_ZERO';//obj.Invoice__r.Tax_Classification_Code__c != null ? obj.Invoice__r.Tax_Classification_Code__c : 'AE_ZERO';//'AE_STD_5%'; //Tax Classification Code?
        
        if( obj.Transaction_Type1__c!=null)
            line.ATTRIBUTE9 = obj.Transaction_Type1__r.AR_Transaction_Type_Name__c;//Transaction_Type_Id__c;
        
        line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Debit_Memo_Date__c);
        line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.Debit_Memo_Date__c);
        line.AttributeDate3 = category == 'Reversal' ? yyyymmddDateFormat(obj.Cancellation_GL_Date__c):yyyymmddDateFormat(obj.GL_Date__c); //reversal changes added by komal S V2.1
        //line.ATTRIBUTENUMBER1 = String.valueOf(obj.Applied_Amount_Number__c);
        line.ATTRIBUTENUMBER1 = String.valueOf(obj.Debit_Memo_Amount_Project_Currency__c);              
        lineList.add(line);
        return lineList;
        
    }
    
    //======END DEBIT MEMO=================
    
    
    //======START RECIEPT =================
        
    public static List<JournalLineWraper> RecieptCalloutData(List<Receipt__c> recieptList, String recieptCategory) {
        system.debug('recieptList>>'+recieptList);
        List<Exception__c> LogList= new List<Exception__c>();
        payloadRecordList = new List<JournalLineWraper>();
        for(Receipt__c obj: recieptList){
            try{
                JournalLineWraper  journalObj = new JournalLineWraper();
                String period;
    
                // ✅ Updated: period now also handles the two new reversal categories
                if(recieptCategory == 'ReversalIdentified' || recieptCategory == 'ReversalUnidentified')
                    period = getPeritodStr(obj.Reversal_GL_Date__c);
                else if(recieptCategory == 'unidentified')
                    period = getPeritodStr(obj.GL_Date_Unidentified__c);
                else
                    period = getPeritodStr(obj.GL_Date__c);
    
                journalObj.journalcategory = 'SF-Receipt';
                String description;
    
                if(recieptCategory == 'unidentified'){
                    description = Period+'-'+ obj.Receipt_Name__c;
                    journalObj.linedescription = description;
                    journalObj.Version = '0';
                    journalObj.OldReferenceRecordId = '';
                    journalObj.OldVersion = '';
    
                } else if(recieptCategory == 'Identified'){
                    if(obj.Customer_Unit__r.Account__r.Name != null){
                        description = Period+'-'+ obj.Receipt_Name__c+'-'+(obj.Customer_Name__c.length()<20 ? obj.Customer_Name__c : obj.Customer_Name__c.substring(0,20));
                    } else {
                        description = Period+'-'+ obj.Receipt_Name__c;
                    }
                    journalObj.Version = '1';
                    if(obj.Is_Converted_To_Identified__c == true || obj.Is_KYC_done_after_receipt__c == true){
                        journalObj.OldReferenceRecordId = obj.id;
                        journalObj.OldVersion = '0';
                    } else {
                        journalObj.OldReferenceRecordId = '';
                        journalObj.OldVersion = '';
                    }
    
                // ✅ New category: ReversalUnidentified
                } else if(recieptCategory == 'ReversalUnidentified'){
                    description = Period+'-'+ obj.Receipt_Name__c;
    
                // ✅ New category: ReversalIdentified
                } else if(recieptCategory == 'ReversalIdentified'){
                    if(obj.Customer_Unit__r.Account__r.Name != null){
                        description = Period+'-'+ obj.Receipt_Name__c+'-'+(obj.Customer_Name__c.length()<20 ? obj.Customer_Name__c : obj.Customer_Name__c.substring(0,20));
                    } else {
                        description = Period+'-'+ obj.Receipt_Name__c;
                    }
                }
    
                // ✅ Updated: replaced obj.Is_Receipt_Reversed__c == true with new category checks
                if(recieptCategory == 'ReversalUnidentified'){
                    journalObj.InvoiceAmount = -obj.Receipt_Amount_Number__c;
                    journalObj.Version = '2';
                    journalObj.OldVersion = '0';
                    journalObj.OldReferenceRecordId = obj.id;
    
                } else if(recieptCategory == 'ReversalIdentified'){
                    journalObj.InvoiceAmount = -obj.Receipt_Amount_Number__c;
                    journalObj.Version = '2';
                    journalObj.OldVersion = '1';
                    journalObj.OldReferenceRecordId = obj.id;
    
                } else {
                    journalObj.InvoiceAmount = obj.Receipt_Amount_Number__c;
                }
    
                journalObj.RecordId = obj.id;
                journalObj.sourcesystem = 'Salesforce';
                journalObj.ledger = 'SAMANA_DEV_LEDGER';
                journalObj.journalbatch = description;
                journalObj.batchdescription = description;
                journalObj.accountingperiod = Period;
                journalObj.glsource = 'Salesforce';
                journalObj.journalname = obj.CreatedBy.name+' | '+description;
                journalObj.journaldescription = description;
                journalObj.linedescription = (obj.Description__c != null && String.isNotBlank(obj.Description__c)) ? obj.Description__c : description;
                journalObj.linedescription = (journalObj.linedescription).replaceAll('null', 'nul-');
    
                journalObj.CreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
                journalObj.currencyType = obj.Currency__c;
    
                if(obj.Exchange_Rate_Type__c != null)
                    journalObj.UserCurrencyConversionType = obj.Exchange_Rate_Type__c;
                if(obj.Exchange_Rate__c != null)
                    journalObj.ConversionRate = String.valueOf(obj.Exchange_Rate__c);
                if(obj.Exchange_Rate_Date__c != null && obj.Currency__c != 'AED')
                    journalObj.ConversionDate = yyyymmddDateFormat(obj.Exchange_Rate_Date__c);
                if(obj.Receipt_Amount_Project_Currency__c != null)
                    journalObj.FunctionalAmount = (recieptCategory == 'ReversalUnidentified' || recieptCategory == 'ReversalIdentified') ? 
                                                   - obj.Receipt_Amount_Project_Currency__c : obj.Receipt_Amount_Project_Currency__c;
    
                // Updated: accountingdate reversal condition now uses new categories
                if(obj.GL_Date__c != null && recieptCategory == 'Identified' && obj.Customer_Unit__c != null) {
                    journalObj.accountingdate = yyyymmddDateFormat(obj.GL_Date__c);
                } else if(obj.GL_Date_Unidentified__c != null && recieptCategory == 'unidentified') {
                    journalObj.accountingdate = yyyymmddDateFormat(obj.GL_Date_Unidentified__c);
                } else if(obj.Reversal_GL_Date__c != null &&
                        (recieptCategory == 'ReversalIdentified' || recieptCategory == 'ReversalUnidentified')) {
                    journalObj.accountingdate = yyyymmddDateFormat(obj.Reversal_GL_Date__c);
                }
    
                if(obj.Is_Migrated__c)
                    journalObj.MigratedFlag = 'Y';
    
                journalObj.Lines = RecieptCalloutLines(obj, recieptCategory);
                payloadRecordList.add(journalObj);
    
            } catch (System.StringException ex) {
                system.debug('ex>>' + ex.getMessage());
                LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
            } catch (Exception e) {
                system.debug('Unexpected error: ' + e.getMessage());
                LogList.add(Logger.createExceptionLog('Exception', e, 'Integration Exception', null));
            }
        }
        return payloadRecordList;
     }
     
     public static List<JournalLineWraperLine> RecieptCalloutLines(Receipt__c obj, String recieptCategory){
        
        List<JournalLineWraperLine> lineList = new List<JournalLineWraperLine>();
        
        JournalLineWraperLine line = new JournalLineWraperLine();
        line.ContextFlexField = 'Receipt';
        line.ATTRIBUTE3 = obj.Name;//Receipt_Number__c;
        line.ATTRIBUTE4 = obj.Receipt_Method__r.Name;
        line.ATTRIBUTE7 = '';
        line.ATTRIBUTE9 = '';
        line.ATTRIBUTE8 = 'unidentified';
        
        line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Receipt_Date__c);
        //line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.GL_Date__c); commented by Vikas
        // Added by Vikas Start
        if(obj.GL_Date__c!=null && recieptCategory == 'Identified' && obj.Customer_Unit__c != null) {
               line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.GL_Date__c);//yyyymmddDateFormat(obj.Receipt_Date__c); 
        }
        else if(obj.GL_Date_Unidentified__c != null && recieptCategory == 'unidentified') {
                line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.GL_Date_Unidentified__c);
        }
        else if(obj.Reversal_GL_Date__c != null && 
        (recieptCategory == 'ReversalIdentified' || recieptCategory == 'ReversalUnidentified')) {
                line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.Reversal_GL_Date__c);
        }
        // Added by Vikas End
        if(obj.Mode_of_Payment__c == 'Cheque') {
            line.ReconciliationReference= obj.Payment_ReferenceId__c != null ? obj.Payment_ReferenceId__c : obj.Cheque__c;
        }
        else {
            line.ReconciliationReference= obj.Payment_ReferenceId__c;
        }
        
        
        if(recieptCategory == 'Identified'|| recieptCategory == 'ReversalIdentified') {
            line.ATTRIBUTE1 = obj.Customer_Unit__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.Customer_Unit__r.Account__r.Account_Number__c;
            if(obj.Sales_Booking__c!=null && obj.Sales_Booking__r.Project__c !=null)
                line.ATTRIBUTE5 = obj.Sales_Booking__r.Project__r.Project_Code__c;
            line.ATTRIBUTE6 = obj.Customer_Unit__r.Name;
                line.ATTRIBUTE8 = 'Identified';
        }
        
        if(obj.EOI__c!=null)
            line.Attribute10 = obj.EOI__r.name;
        
        lineList.add(line);
        
        return lineList;
        
    }
    //======END RECIEPT =================
    
    //======START Appy/unApply RECIEPT =================
    
    public static List<JournalLineWraper> RecieptApplyUnapplyCalloutData(List<Transaction__c> TransactionList, String recieptCategory){
        system.debug('TransactionList>>'+TransactionList);
        List<Exception__c> LogList= new List<Exception__c>();
        try{
            payloadRecordList = new List<JournalLineWraper>();
            for(Transaction__c obj: TransactionList){
                
                JournalLineWraper  journalObj = new JournalLineWraper();
                String period = getPeritodStr(obj.CreatedDate.date());
                String description = Period+'-'+ obj.Receipt__r.Receipt_Name__c;//+'-'+obj.Receipt__r.Sales_Booking__r.Account__r.name ;
                
                journalObj.RecordId = obj.id ;
                journalObj.PaasId = obj.OIC_Paas_Id__c;
                journalObj.sourcesystem = 'Salesforce' ;
                journalObj.ledger = 'SAMANA_DEV_LEDGER' ;
                journalObj.journalbatch = description;
                journalObj.batchdescription = description;
                journalObj.accountingperiod = Period;
                journalObj.glsource = 'Salesforce';
                journalObj.journalname = description;
                journalObj.journaldescription = description;
                
                journalObj.CreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
                
                journalObj.journalcategory = 'SF-Receipt';
                //journalObj.currencyType = obj.Receipt__r.Currency__c;
                  journalObj.currencyType = 'AED'; //Added to hardcode the value as AED - By Vikas
                
                
                /*if(obj.Receipt__r.Exchange_Rate_Type__c!=null)
                    journalObj.UserCurrencyConversionType = obj.Receipt__r.Exchange_Rate_Type__c;
                if(obj.Receipt__r.Exchange_Rate__c!=null)
                    journalObj.ConversionRate = String.valueOF(obj.Receipt__r.Exchange_Rate__c);*/
                
                if(obj.Receipt__r.Exchange_Rate_Type__c != null) {
                    journalObj.UserCurrencyConversionType = obj.Receipt__r.Exchange_Rate_Type__c;
                }
                
                if(obj.Receipt__r.Exchange_Rate_Date__c!=null && obj.Receipt__r.Currency__c != 'AED') {
                    journalObj.ConversionDate = yyyymmddDateTimeFormat(obj.Receipt__r.Exchange_Rate_Date__c);
                }
                if(obj.Receipt__r.Receipt_Amount_Project_Currency__c != null) {
                    journalObj.FunctionalAmount = obj.Receipt__r.Receipt_Amount_Project_Currency__c;
                }
                
                journalObj.ConversionRate = '1'; // Added to hard code the value of Exchange_Rate__c =1 - By Vikas
                
                
                // journalObj.InvoiceAmount = obj.Amount_Number__c;
                //journalObj.InvoiceAmount = obj.Receipt__r.Receipt_Amount_Number__c;
                journalObj.InvoiceAmount = obj.Receipt__r.Receipt_Amount_Project_Currency__c; //Changed the field Type- By Vikas

                
                if(obj.GL_Date__c!=null){
                    journalObj.accountingdate = yyyymmddDateFormat(obj.GL_Date__c);//yyyymmddDateFormat(obj.Receipt__r.Receipt_Date__c);
                }
                journalObj.linedescription = description;//'Line item for transaction';
                
                if(recieptCategory == 'Application'){
                    journalObj.Version = '0';
                    journalObj.OldReferenceRecordId = obj.Receipt__c;
                    journalObj.OldVersion = '1';
                }
                else if(recieptCategory == 'Unapplication'){
                    journalObj.Version = '0';
                    journalObj.OldReferenceRecordId = obj.Applied_Transaction__c;
                    journalObj.OldVersion = '0';
                }
                
                if((obj.Receipt__c!=null && obj.Receipt__r.Is_Migrated__c) )//&& ((obj.Invoice_Item__c!=null && obj.Invoice_Item__r.Invoice__r.Is_Migrated__c) || (obj.Debit_Memo__c!=null && obj.Debit_Memo__r.Is_Migrated__c)))
                    journalObj.MigratedFlag='Y';
                journalObj.Lines = RecieptApplyUnapplyCalloutLines(obj,recieptCategory);
                
                
                payloadRecordList.add(journalObj);
            }
        }catch (System.StringException ex) {
            system.debug('ex>>' + ex.getMessage());
            LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
        }catch(exception ex){
            system.debug('ex>>'+ex.getmessage());
            LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        }finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
            
        }
        return payloadRecordList;
    }
    
    public static List<JournalLineWraperLine> RecieptApplyUnapplyCalloutLines(Transaction__c obj, String recieptCategory){
        
        List<JournalLineWraperLine> lineList = new List<JournalLineWraperLine>();
        
        JournalLineWraperLine line = new JournalLineWraperLine();
        //line.ReconciliationReference=obj.Receipt__r.Name;//Receipt_Number__c;
        if(obj.Receipt__r.Mode_of_Payment__c == 'Cheque') { line.ReconciliationReference = obj.Receipt__r.Payment_ReferenceId__c != null ? obj.Receipt__r.Payment_ReferenceId__c : obj.Receipt__r.Cheque__c;
        }
        else {line.ReconciliationReference = obj.Receipt__r.Payment_ReferenceId__c;
        }
        line.ContextFlexField = 'Receipt';
        line.ATTRIBUTE1 = obj.Receipt__r.Sales_Booking__r.Account__r.name ;
        line.ATTRIBUTE2 = obj.Name; //Added by Komal S
        //line.ATTRIBUTE2 = obj.Receipt__r.Sales_Booking__r.Account__r.Account_Number__c; Commented by Komal S
        line.ATTRIBUTE3 = obj.Receipt__r.Name;
        line.ATTRIBUTE4 = obj.Receipt__r.Receipt_Method__r.Name;
        line.ATTRIBUTE5 = obj.Receipt__r.Sales_Booking__r.Project__r.Project_Code__c;
        line.ATTRIBUTE6 = obj.Receipt__r.Customer_Unit__r.Name;
        
        if(obj.Invoice_Item__c != null){
            line.ATTRIBUTE7 = obj.Invoice_Item__r.Invoice__r.Name;
            if( obj.Invoice_Item__r.Transaction_Type__c!=null) {
                line.ATTRIBUTE11 =obj.Invoice_Item__r.Transaction_Type__r.AR_Transaction_Type_Name__c;
            }
            else if( obj.Invoice_Item__r.Invoice__r.Transaction_Type__c!=null) {
                line.ATTRIBUTE11 =obj.Invoice_Item__r.Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c;
            }
            if(obj.Invoice_Item__r.Invoice__r.Is_Migrated__c)
                line.Attribute12 ='Y';
        }else if(obj.Debit_Memo__c != null){
            line.ATTRIBUTE7 = obj.Debit_Memo__r.Name;
            if( obj.Debit_Memo__r.Transaction_Type1__c!=null)
                line.ATTRIBUTE11 = obj.Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c;
            if(obj.Debit_Memo__r.Is_Migrated__c)
                line.Attribute12 ='Y';
        }
        /*
        if(recieptCategory == 'Application'){
        line.ATTRIBUTE8 = 'Application';
        }
        else if(recieptCategory == 'Unapplication'){
        line.ATTRIBUTE8 = 'Unapplication';
        }*/
        
        line.ATTRIBUTE8 =recieptCategory;
        line.ATTRIBUTE9 = String.valueOF(obj.Amount_Number__c);//.removeEnd('0');
        
        line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Trnasaction_Date__c);
        line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.GL_Date__c);
        
        lineList.add(line);
        return lineList;
        
    }
    //======END Appy/unApply RECIEPT =================
    
    //=====START CREDIT MEMO==================
    
    
    public static List<JournalLineWraper> CreditMemoCalloutData(List<Credit_Memo__c> CreditMemoList,String category){
        system.debug('CreditMemoList>>'+CreditMemoList);
        payloadRecordList = new List<JournalLineWraper>();
        List<Id> invoiceIdSet = new List<Id>();
        Map<Id,List<Invoice_Item__c>> mapOfInvIdToInvItemList = new Map<Id,List<Invoice_Item__c>>();
          for(Credit_Memo__c obj: CreditMemoList){
                if(obj.Invoice__c != null) {
                    invoiceIdSet.add(obj.Invoice__c);
                }
          }
        
        if(!invoiceIdSet.isEmpty()) {
            List<Invoice_Item__c> invoiceItemList = QueryHelper.getInvoiceItemRecords(invoiceIdSet);
            if(!invoiceItemList.isEmpty()) {
                for(Invoice_Item__c invItem : invoiceItemList) {
                    if (!mapOfInvIdToInvItemList.containsKey(invItem.Invoice__c)) {
                        mapOfInvIdToInvItemList.put(invItem.Invoice__c, new List<Invoice_Item__c>());
                    }
                    mapOfInvIdToInvItemList.get(invItem.Invoice__c).add(invItem);
                }
            }
        }
        for(Credit_Memo__c obj: CreditMemoList){
            
            JournalLineWraper  journalObj = new JournalLineWraper();
            String period = category == 'Reversal' ? getPeritodStr((obj.Cancellation_GL_Date__c)) : getPeritodStr((obj.GL_Date__c));//.date());//reveral part changes added by Komal S V2.0
            String description;
            
            if(obj.Debit_Memo__c != null && obj.Debit_Memo__r.Invoice__c != null){
                description = Period+'-'+ obj.Name+'-'+obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
            }else if(obj.Customer_Unit__c != null && obj.Invoice__c == null){
                //description = Period+'-'+ obj.Name+'-'+obj.Customer_Unit__r.Account__r.Account_Number__c ;
                description = Period+'-'+ obj.Name+'-'+ (obj.Customer_Unit__r.Account__r.Account_Number__c != null ?obj.Customer_Unit__r.Account__r.Account_Number__c:'');
            }else if(obj.Invoice__c != null){
                description = Period+'-'+ obj.Name+'-'+obj.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
            }
            
            journalObj.Version = category == 'Reversal' ?'1':'0'; //Reversal version as 1 added by Komal S
            if(category == 'Reversal') { //Added by Komal S
                journalObj.OldVersion ='0';
                journalObj.OldReferenceRecordId = obj.id;
            }
            journalObj.RecordId = obj.id;
            journalObj.sourcesystem = 'Salesforce' ;
            journalObj.ledger = 'SAMANA_DEV_LEDGER' ;
            journalObj.journalbatch = description;
            journalObj.batchdescription = description;
            journalObj.accountingperiod = Period;
            journalObj.glsource = 'Salesforce';
            journalObj.journalname = description;
            journalObj.journaldescription = description;
            journalObj.journalcategory = 'SF-Credit Note';
            journalObj.currencyType = obj.Currency__c;
            journalObj.UserCurrencyConversionType = 'Corporate';
            journalObj.ConversionRate = '1.0';
            journalObj.CreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
            journalObj.InvoiceAmount = category =='Reversal' ? -(obj.Credit_Amount_inclusive_vat__c) : obj.Credit_Amount_inclusive_vat__c;
            
            journalObj.accountingdate = category == 'Reversal' ? yyyymmddDateFormat(obj.Cancellation_GL_Date__c) : yyyymmddDateFormat(obj.GL_Date__c);//yyyymmddDateFormat((obj.createdDate).date());//reveral part changes added by Komal S V2.0
            
            if(String.isNotBlank(obj.Memo_Description__c))
                journalObj.linedescription = obj.Memo_Description__c;
            else
                journalObj.linedescription = 'Line item for transaction';//obj.Memo_Description__c;
            
            if(obj.Is_Migrated__c)//||(obj.Invoice__c!=null && obj.Invoice__r.Is_Migrated__c)||(obj.Debit_Memo__c!=null && obj.Debit_Memo__r.Is_Migrated__c))
                journalObj.MigratedFlag='Y';
            
            journalObj.Lines = CreditMemoCalloutLines(obj,category,mapOfInvIdToInvItemList);
            
            
            payloadRecordList.add(journalObj);
        }
        
        return payloadRecordList;
    }
    
    public static List<JournalLineWraperLine> CreditMemoCalloutLines(Credit_Memo__c obj, String category, 
                                                                 Map<Id,List<Invoice_Item__c>> mapOfInvIdToInvItemList) {       
        List<JournalLineWraperLine> lineList = new List<JournalLineWraperLine>();
        
        String customerName = null;
        String customerNumber = null;
        decimal vat1 = obj.Vat__c;
        
        // Check if Credit Memo Items exist
        Boolean hasCreditMemoItems = obj.Credit_Memo_Items__r != null && !obj.Credit_Memo_Items__r.isEmpty();
        
        if(hasCreditMemoItems) {
            // Process multiple Credit Memo Items
            for(Credit_Memo_Item__c item : obj.Credit_Memo_Items__r) {
                JournalLineWraperLine line = new JournalLineWraperLine();
                line.ContextFlexField = 'Invoice';
        
        if(obj.Debit_Memo__c != null && obj.Debit_Memo__r.Invoice__c != null){
            line.ATTRIBUTE1 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
            line.ATTRIBUTE3 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Project__r.Project_Code__c;
            line.ATTRIBUTE5 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.name;
            line.ATTRIBUTE6 = obj.Debit_Memo__r.Invoice__r.Sales_Booking__r.name ;
                    line.Attribute10 = obj.Debit_Memo__r.Name;
            
                    if(obj.Debit_Memo__r.Transaction_Type1__c != null)
                line.ATTRIBUTE11 = obj.Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c;
            if(obj.Debit_Memo__r.Is_Migrated__c)
                        line.Attribute12 = 'Y';
            
                    line.ATTRIBUTENUMBER1 = category == 'Reversal' ? String.valueOf(-(item.Total_Due_Amount_inclusive_vat__c)) : String.valueOf(item.Total_Due_Amount_inclusive_vat__c);
            
                }
                else if(obj.Customer_Unit__c != null && obj.Invoice__c == null){
            line.ATTRIBUTE1 = obj.Customer_Unit__r.Account__r.Name;
            customerName = obj.Customer_Unit__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.Customer_Unit__r.Account__r.Account_Number__c;
            customerNumber = obj.Customer_Unit__r.Account__r.Account_Number__c;
                    if(obj.Credit_Memo_Type__c != null && obj.Credit_Memo_Type__c == 'Fund Transfer') {
                line.ATTRIBUTE3 = obj.Case__c != null && obj.Case__r.Existing_Customer_Unit__c != null ? obj.Case__r.Existing_Customer_Unit__r.Project__r.Project_Code__c : '';
            }
            else {
                line.ATTRIBUTE3 = obj.Customer_Unit__r.Project__r.Project_Code__c;
            }
            
            line.ATTRIBUTE5 = obj.Customer_Unit__r.name;
            line.ATTRIBUTE6 = obj.Customer_Unit__r.Sales_Booking__r.name;
                }
                else if(obj.Invoice__c != null) {
            line.ATTRIBUTE1 = obj.Invoice__r.Customer_Unit__r.Account__r.Name;
            line.ATTRIBUTE2 = obj.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
            line.ATTRIBUTE3 = obj.Invoice__r.Customer_Unit__r.Project__r.Project_Code__c;
            line.ATTRIBUTE5 = obj.Invoice__r.Customer_Unit__r.name;
            line.ATTRIBUTE6 = obj.Invoice__r.Sales_Booking__r.name ;
                    line.Attribute10 = obj.Invoice__r.Name;
            
                    if(item.Transaction_Type__c != null) {
                        line.ATTRIBUTE9 = item.Transaction_Type__r.AR_Transaction_Type_Name__c;
                    }
                    if(mapOfInvIdToInvItemList != null && mapOfInvIdToInvItemList.containsKey(obj.Invoice__c)) {
                        List<Invoice_Item__c> invItemList = mapOfInvIdToInvItemList.get(obj.Invoice__c);
                        for(Invoice_Item__c invItem : invItemList) {
                            if(invItem.Item_Type__c == item.Item_Type__c) {
                                if(invItem.Transaction_Type__c != null) {
                                    line.ATTRIBUTE11 = invItem.Transaction_Type__r.AR_Transaction_Type_Name__c;
                                }
                            }
                        }
                    }                               
            if(obj.Invoice__r.Is_Migrated__c)
                        line.Attribute12 = 'Y';
                    line.ATTRIBUTENUMBER1 = category == 'Reversal' ? String.valueOf(-(item.Total_Due_Amount_inclusive_vat__c)) : String.valueOf(item.Total_Due_Amount_inclusive_vat__c);
            
        }
        
                line.ATTRIBUTE4 = obj.Name;
                line.ATTRIBUTE7 = '0';
        if(obj.Vat__c == 5){
            line.ATTRIBUTE8 = 'AE_STD_5%';         
        }else{ 
            line.ATTRIBUTE8 = 'AE_ZERO';  
        }
        
        line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Credit_Memo_Date__c);
        line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.Credit_Memo_Date__c);
                line.AttributeDate3 = category == 'Reversal' ? yyyymmddDateFormat(obj.Cancellation_GL_Date__c): yyyymmddDateFormat(obj.GL_Date__c);
        
                lineList.add(line);
            }
        }
        else {
            // Process single Credit Memo (no items)
            JournalLineWraperLine line = new JournalLineWraperLine();
            line.ContextFlexField = 'Invoice';
            
            if(obj.Debit_Memo__c != null && obj.Debit_Memo__r.Invoice__c != null){
                line.ATTRIBUTE1 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Name;
                line.ATTRIBUTE2 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
                line.ATTRIBUTE3 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.Project__r.Project_Code__c;
                line.ATTRIBUTE5 = obj.Debit_Memo__r.Invoice__r.Customer_Unit__r.name;
                line.ATTRIBUTE6 = obj.Debit_Memo__r.Invoice__r.Sales_Booking__r.name ;
                line.Attribute10 = obj.Debit_Memo__r.Name;
                
                if(obj.Debit_Memo__r.Transaction_Type1__c != null)
                    line.ATTRIBUTE11 = obj.Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c;
                if(obj.Debit_Memo__r.Is_Migrated__c)
                    line.Attribute12 = 'Y';
                
                line.ATTRIBUTENUMBER1 = category == 'Reversal' ? String.valueOf(-(obj.Credit_Amount_inclusive_vat__c)) : String.valueOf(obj.Credit_Amount_inclusive_vat__c);
                
            }
            else if(obj.Customer_Unit__c != null && obj.Invoice__c == null){
                line.ATTRIBUTE1 = obj.Customer_Unit__r.Account__r.Name;
                customerName = obj.Customer_Unit__r.Account__r.Name;
                line.ATTRIBUTE2 = obj.Customer_Unit__r.Account__r.Account_Number__c;
                customerNumber = obj.Customer_Unit__r.Account__r.Account_Number__c;
                if(obj.Credit_Memo_Type__c != null && obj.Credit_Memo_Type__c == 'Fund Transfer') {
                    line.ATTRIBUTE3 = obj.Case__c != null && obj.Case__r.Existing_Customer_Unit__c != null ? obj.Case__r.Existing_Customer_Unit__r.Project__r.Project_Code__c : '';
                }
                else {
                    line.ATTRIBUTE3 = obj.Customer_Unit__r.Project__r.Project_Code__c;
                }
                
                line.ATTRIBUTE5 = obj.Customer_Unit__r.name;
                line.ATTRIBUTE6 = obj.Customer_Unit__r.Sales_Booking__r.name;
            }
            else if(obj.Invoice__c != null){
                line.ATTRIBUTE1 = obj.Invoice__r.Customer_Unit__r.Account__r.Name;
                line.ATTRIBUTE2 = obj.Invoice__r.Customer_Unit__r.Account__r.Account_Number__c;
                line.ATTRIBUTE3 = obj.Invoice__r.Customer_Unit__r.Project__r.Project_Code__c;
                line.ATTRIBUTE5 = obj.Invoice__r.Customer_Unit__r.name;
                line.ATTRIBUTE6 = obj.Invoice__r.Sales_Booking__r.name ;
                line.Attribute10 = obj.Invoice__r.Name;
                
                if(obj.Invoice__r.Transaction_Type__c != null)
                    line.ATTRIBUTE11 = obj.Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c;
                if(obj.Invoice__r.Is_Migrated__c)
                    line.Attribute12 = 'Y';
                line.ATTRIBUTENUMBER1 = category == 'Reversal' ? String.valueOf(-(obj.Credit_Amount_inclusive_vat__c)) : String.valueOf(obj.Credit_Amount_inclusive_vat__c);
                
            }
            
            line.ATTRIBUTE4 = obj.Name;
            line.ATTRIBUTE7 = '0';
            if(obj.Vat__c == 5){
                line.ATTRIBUTE8 = 'AE_STD_5%';         
            }else{ 
                line.ATTRIBUTE8 = 'AE_ZERO';  
            }
            
            if(obj.Transaction_Type__c != null)
                line.ATTRIBUTE9 = obj.Transaction_Type__r.AR_Transaction_Type_Name__c;
            
            line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Credit_Memo_Date__c);
            line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.Credit_Memo_Date__c);
            line.AttributeDate3 = category == 'Reversal' ? yyyymmddDateFormat(obj.Cancellation_GL_Date__c): yyyymmddDateFormat(obj.GL_Date__c);
            
            // Handle Admin Credit Memo Type with Transaction Type 2
        if(obj.Credit_Memo_Type__c != null && obj.Credit_Memo_Type__c.containsIgnoreCase('Admin') && obj.Transaction_Type_2__c != null) {
            
                String revenueStr = obj.Due_Amount__c != null ? String.valueOf(obj.Due_Amount__c + (obj.Due_Amount__c * vat1/100)) : '';            
                if(revenueStr != '')
                    line.ATTRIBUTENUMBER1 = category == 'Reversal' ? '-' + revenueStr : revenueStr;
           
            JournalLineWraperLine line1 = new JournalLineWraperLine();
            line1.ContextFlexField = 'Invoice';
            line1.ATTRIBUTE1 = line.ATTRIBUTE1;
            line1.ATTRIBUTE2 = line.ATTRIBUTE2;
            line1.ATTRIBUTE3 = line.ATTRIBUTE3;
            line1.ATTRIBUTE4 = line.ATTRIBUTE4;
            line1.ATTRIBUTE5 = line.ATTRIBUTE5;
            line1.ATTRIBUTE6 = line.ATTRIBUTE6;
            line1.ATTRIBUTE7 = line.ATTRIBUTE7;
            line1.ATTRIBUTE8 = line.ATTRIBUTE8;
            line1.ATTRIBUTE9 = obj.Transaction_Type_2__r.AR_Transaction_Type_Name__c;
            line1.Attribute10 = line.Attribute10;
            line1.ATTRIBUTE11 = obj.Invoice__r.Transaction_Type2__r.AR_Transaction_Type_Name__c;
            line1.Attribute12 = line.Attribute12;
            line1.ATTRIBUTEDATE1 = line.ATTRIBUTEDATE1;
            line1.ATTRIBUTEDATE2 = line.ATTRIBUTEDATE2;
            line1.AttributeDate3 = line.AttributeDate3;
            
                String payableStr1 = obj.Immediate_Registration_fees__c != null ? String.valueOf(obj.Immediate_Registration_fees__c + (obj.Immediate_Registration_fees__c * vat1/100)) : '';            
                if(payableStr1 != '')
                    line1.ATTRIBUTENUMBER1 = category == 'Reversal' ? '-' + payableStr1 : payableStr1;
            
            lineList.add(line1);
        }
        
        lineList.add(line);
        }
        
        return lineList;
    }
    
    //======END CREDIT MEMO=================
    
    
    //======START Appy/unApply CREDIT MEMO =================
    
    public static List<JournalLineWraper> creditMemoApplyUnapplyCalloutData(List<Transaction__c> TransactionList, String recieptCategory){
        system.debug('TransactionList>>'+TransactionList);
        system.debug('recieptCategory>>'+recieptCategory);
        payloadRecordList = new List<JournalLineWraper>();
        for(Transaction__c obj: TransactionList){
            if(obj.Credit_Memo__r.Name==null){
                system.debug('obj>>'+obj.Id);
                continue;
            }
            
            JournalLineWraper  journalObj = new JournalLineWraper();
            String period = getPeritodStr((obj.createdDate).date());
            String description = Period+'-'+ obj.Credit_Memo__r.Name;//+'-'+obj.Credit_Memo__r.Customer_Unit__r.Account__r.Account_Number__c;
            
            journalObj.RecordId = obj.id;
            journalObj.PaasId = obj.OIC_Paas_Id__c;
            journalObj.sourcesystem = 'Salesforce' ;
            journalObj.ledger = 'SAMANA_DEV_LEDGER' ;
            journalObj.journalbatch = description;
            journalObj.batchdescription = description;
            journalObj.accountingperiod = Period;
            journalObj.glsource = 'Salesforce';
            journalObj.journalname = description;
            journalObj.journaldescription = description;
            journalObj.journalcategory = 'SF-Credit Note';
            journalObj.currencyType = obj.Credit_Memo__r.Currency__c;
            journalObj.UserCurrencyConversionType = 'Corporate';
            journalObj.ConversionRate = '1.0';
            journalObj.CreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
            journalObj.InvoiceAmount = obj.Credit_Memo__r.Credit_Amount_inclusive_vat__c;
            
            journalObj.accountingdate = yyyymmddDateFormat(obj.GL_Date__c);//yyyymmddDateFormat((obj.createdDate).date());
            
            if(String.isNotBlank(obj.Credit_Memo__r.Memo_Description__c))
                journalObj.linedescription = obj.Credit_Memo__r.Memo_Description__c;
            else
                journalObj.linedescription = 'Line item for transaction';//obj.Memo_Description__c;
            
            
            if( (obj.Credit_Memo__c!=null && obj.Credit_Memo__r.Is_Migrated__c) )//&& ( (obj.Debit_Memo__c!=null && obj.Debit_Memo__r.Is_Migrated__c)||(obj.Invoice_Item__c!=null && obj.Invoice_Item__r.Invoice__r.Is_Migrated__c)))
                journalObj.MigratedFlag='Y';
            journalObj.Lines = creditMemoApplyUnapplyCalloutDataLines(obj, recieptCategory);
            
            payloadRecordList.add(journalObj);
        }
        
        return payloadRecordList;
    }
    
    public static List<JournalLineWraperLine> creditMemoApplyUnapplyCalloutDataLines(Transaction__c obj, String recieptCategory){
        //for revenue/singleitem
        List<JournalLineWraperLine> lineList = new List<JournalLineWraperLine>();
        JournalLineWraperLine line = new JournalLineWraperLine();
        //line.ReconciliationReference=obj.Name;
        line.ContextFlexField = 'Invoice';
        line.ATTRIBUTE1 = obj.Credit_Memo__r.Customer_Unit__r.Account__r.Name;
        line.ATTRIBUTE2 = obj.Name; // Added by Komal S
        //line.ATTRIBUTE2 = obj.Credit_Memo__r.Customer_Unit__r.Account__r.Account_Number__c; Commented by Komal S
        line.ATTRIBUTE3 = obj.Credit_Memo__r.Customer_Unit__r.Project__r.Project_Code__c;
        line.ATTRIBUTE4 = obj.Credit_Memo__r.Name;//obj.Invoice__r.Name__c;
        line.ATTRIBUTE5 = obj.Credit_Memo__r.Customer_Unit__r.name;
        
        if(obj.Debit_Memo__c != null ){
            if(obj.Debit_Memo__r.Invoice__c != null)
                line.ATTRIBUTE6 = obj.Debit_Memo__r.Invoice__r.Sales_Booking__r.name ;
            else if(obj.Debit_Memo__r.Customer_Unit__c!=null)
                line.ATTRIBUTE6 = obj.Debit_Memo__r.Customer_Unit__r.Sales_Booking__r.Name;
            
            line.Attribute10 = obj.Debit_Memo__r.Name;
            
            if( obj.Debit_Memo__r.Transaction_Type1__c!=null)
                line.ATTRIBUTE11 = obj.Debit_Memo__r.Transaction_Type1__r.AR_Transaction_Type_Name__c;
            if(obj.Debit_Memo__r.Is_Migrated__c)
                line.Attribute12 ='Y';
            
        }else if(obj.Invoice_Item__r.Invoice__c != null){
            line.ATTRIBUTE6 = obj.Invoice_Item__r.Invoice__r.Sales_Booking__r.name ;
            line.Attribute10 = obj.Invoice_Item__r.Invoice__r.Name;
            if( obj.Invoice_Item__r.Transaction_Type__c != null) {
                line.ATTRIBUTE11 = obj.Invoice_Item__r.Transaction_Type__r.AR_Transaction_Type_Name__c;
            }
            else if( obj.Invoice_Item__r.Invoice__r.Transaction_Type__c != null) {
                line.ATTRIBUTE11 = obj.Invoice_Item__r.Invoice__r.Transaction_Type__r.AR_Transaction_Type_Name__c;
            }
            if(obj.Invoice_Item__r.Invoice__r.Is_Migrated__c)
                line.Attribute12 ='Y';
        }
        
        if(obj.Credit_Memo__r.Transaction_Type__c!=null)
            line.ATTRIBUTE9 = obj.Credit_Memo__r.Transaction_Type__r.AR_Transaction_Type_Name__c;//Transaction_Type_Id__c;
        
        line.ATTRIBUTE7 = '0';//PaymentPlandaycount
        line.ATTRIBUTE8 = 'AE_ZERO';//'AE_STD_5%'; //Tax Classification Code?
        
        //line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Invoice__r.Payment_Term__r.Payment_Date__c);
        line.ATTRIBUTEDATE1 = yyyymmddDateFormat(obj.Credit_Memo__r.Credit_Memo_Date__c);
        line.ATTRIBUTEDATE2 = yyyymmddDateFormat(obj.Credit_Memo__r.Credit_Memo_Date__c);
        line.AttributeDate3 = yyyymmddDateFormat(obj.Credit_Memo__r.GL_Date__c);
        // line.ATTRIBUTENUMBER1 = String.valueOf(obj.Credit_Memo__r.Applied_Amount_Number__c);
        line.ATTRIBUTENUMBER1 = String.valueOf(obj.Amount_Number__c);
        
        lineList.add(line);
        return lineList;
    }
    
    //======END Appy/unApply CREDIT MEMO =================
    
    public static String getPeritodStr(Date dt){
        return (Utility.getMonthName(dt?.month()) + '-' +String.valueOf(dt?.year())?.subString(2,4));
    }
    
    public static string yyyymmddDateFormat(Date dt){
        if(dt==null)
            return null;
        
        //   return dt.year()+'-'+dt.month()+'-'+dt.day();
        return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');// String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
        
    }
    public static string yyyymmddDateTimeFormat(Datetime dt){
        if(dt==null)
            return null;
        //    return dt.year()+'-'+dt.month()+'-'+dt.day();
        return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');// String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
        
    }

    public static List<JournalLineWraper> merchantSettlementCallout(List<Merchant_Settlement__c> settlementList) {
        List<JournalLineWraper> payloadRecords = new List<JournalLineWraper>();
        Set<Id> bankTransactionSet = new Set<Id>();
        List<Exception__c> LogList= new List<Exception__c>();
        Map<Id,Receipt__c > mapOfBankTransactionToReceipt = new Map<Id,Receipt__c >();
        try {
            for(Merchant_Settlement__c ms : settlementList ) {
                if(ms.Bank_Transaction__c != null) {
                    bankTransactionSet.add(ms.Bank_Transaction__c);
                }
            }
            if(!bankTransactionSet.isEmpty()) {
                List<Receipt__c> receiptList = [Select Id,Bank_Transaction__c,Name,Receipt_Method__r.Name,Settlement_Bank_Receipt_Method_Name__c  from Receipt__c Where Bank_Transaction__c IN:bankTransactionSet];
                for(Receipt__c objReceipt : receiptList) {
                   mapOfBankTransactionToReceipt.put(objReceipt.Bank_Transaction__c,objReceipt); 
                }
            }
            for(Merchant_Settlement__c ms : settlementList) {
                payloadRecords.add(buildRequest(ms,mapOfBankTransactionToReceipt.get(ms.Bank_Transaction__c)));
            }
        } 
        catch (System.StringException ex) {
            system.debug('ex>>' + ex.getMessage());
            LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
        } catch (Exception e) {
            system.debug('Unexpected error: ' + e.getMessage());
            LogList.add(Logger.createExceptionLog('Exception', e, 'Integration Exception', null));
        }
        return payloadRecords;
    }

    private static JournalLineWraper buildRequest(Merchant_Settlement__c ms,Receipt__c receipt) {
        String period = getPeritodStr(ms.Transaction_Date__c);
        String receiptName = receipt != null && receipt.Name != null ? receipt.Name : '';
        String description = period +'-'+receiptName+'-'+ms.Name;
        JournalLineWraper req = new JournalLineWraper();
        req.Version = '';
        req.UserCurrencyConversionType = 'Corporate';
        req.SourceSystem = 'Salesforce';
        req.RecordId = ms.Id;
        //req.PaasId = '';
        req.OldVersion = '';
        req.OldReferenceRecordId = '';
        req.MigratedFlag = '';
        req.LineDescription = description;
        req.Ledger = 'SAMANA_DEV_LEDGER';
        req.JournalName = description;
        req.JournalDescription = description;
        req.JournalCategory = 'SF-Bank Charges';
        req.JournalBatch = description;
        req.InvoiceAmount = ms.Net_Amount__c != null ? ms.Net_Amount__c : 0;
        req.GlSource = 'Salesforce';
        req.CurrencyType = 'AED';
        req.CreationDate = yyyymmddDateTimeFormat(ms.Transaction_Date__c);
        req.ConversionRate = '1.0';
        req.BatchDescription = description;
        req.AccountingPeriod = getPeritodStr(ms.Transaction_Date__c);
        req.AccountingDate = yyyymmddDateFormat(ms.Transaction_Date__c);
        req.ConversionDate = '';
        req.FunctionalAmount = ms.Net_Amount__c;

        JournalLineWraperLine line = new JournalLineWraperLine();
        line.ReconciliationReference = ms.Bank_Transaction__r.Reference_ID__c;
        line.ContextFlexField = 'Receipt';
        line.Attribute9 = ms.Commission_Amount__c != null ? String.valueOf(ms.Commission_Amount__c) : '0';
        line.Attribute7 = ms.VAT_Amount__c != null ? String.valueOf(ms.VAT_Amount__c) :'0';
        line.Attribute4 = receipt != null ? receipt.Receipt_Method__r.Name : '';
        line.Attribute3 = receipt != null ? receipt.Settlement_Bank_Receipt_Method_Name__c : ''; 
        line.Attribute8 = '';

        req.lines = new List<JournalLineWraperLine>{line};
        return req;
    }
    
    public class JournalLineWraper{
        public String PaasId;
        public String RecordId;
        public String SourceSystem; //"SF"
        public String Ledger;
        public String JournalBatch;
        public String BatchDescription;
        public String AccountingPeriod; //Mon-YY -- format only
        public String GlSource;
        public String JournalName;
        public String JournalDescription;
        public String JournalCategory;
        public String CurrencyType;//Currency
        public String UserCurrencyConversionType = 'Corporate';
        public String ConversionRate='1.0';
        public String AccountingDate; //yyyy-mm-dd -- format only
        public String CreationDate;
        public Decimal InvoiceAmount;
        public String LineDescription;
        public String Version;
        public String OldReferenceRecordId;
        public String OldVersion;
        public String MigratedFlag;
        public String ConversionDate;
        public Decimal FunctionalAmount;
        public List<JournalLineWraperLine> lines;
    }
    
    
    public class JournalLineWraperLine{
        public String ContextFlexField; //Invoice or Receipt(the below attribute differs based on the flex-context)
        public String Attribute1;// Customer Name or Receipt Number
        public String Attribute2; //Project Number or Receipt Method
        public String Attribute3;//Unit Number or Unit Number(Receipt)
        public String Attribute4;//Booking Contract Number or Applied Invoice Number
        public String Attribute5;//Booking Contract Number or Applied Invoice Number
        public String Attribute6;//Payment Terms or Receipt Type
        public String Attribute7='0';//Tax Classification Codes
        public String Attribute8='AE_ZERO' ;//Tax Classification Codes  'AE_ZERO';//'AE_STD_5%'
        public String Attribute9;//Transaction Types
        public String Attribute10;///Applied Invoice Number
        public String Attribute11;//Migrated Invoice Transaction Type
        public String Attribute12;//MigratedFlag
        public String AttributeNumber1;
        public String AttributeNumber2;
        
        public String AttributeDate1;//Installment Date or Receipt Date //yyyy-mm-dd -- format only
        public String AttributeDate2;//Invoice Due Date or Receipt GL Date //yyyy-mm-dd -- format only
        public String AttributeDate3;//GL Date
        public String ReconciliationReference;
    }
    
    
    public class ResOutboundStatusData {
        String recordID;
        String code;
        String message;
        String status;
    }
    
    public class ResponseWrapper {
        List<ResponseBodyWrap> P_JSON_RESPONSE;
    }
    
    public class ResponseBodyWrap {
        Public String paas_id;
        Public String record_id;
        Public String message;
        Public String status_code;
    }

    public class OAuthResponse {
        public String access_token;
        public String token_type;
        public Integer expires_in;
    }
    
}