public with sharing class CustomerUnitHandler {

    List<Customer_Unit__c> recordNewList = new List<Customer_Unit__c>();
    List<Customer_Unit__c> recordOldList = new List<Customer_Unit__c>();
    Map<Id, Customer_Unit__c> recordNewMap = new Map<Id, Customer_Unit__c>();
    Map<Id, Customer_Unit__c> recordOldMap = new Map<Id,Customer_Unit__c>();
    Boolean isInsert, isUpdate = false;
    public static boolean recursionController = false;
    
    public CustomerUnitHandler(List<Customer_Unit__c> newList, List<Customer_Unit__c> oldList, Map<Id, Customer_Unit__c> newMap, Map<Id, Customer_Unit__c> oldMap, boolean isInsert, boolean isUpdate) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
    }
    
    public  void BeforeInsertEvent(){

        List<Customer_Unit__c> cuForInsert=new List<Customer_Unit__c>();
        for(Customer_Unit__c cu: this.recordNewList){
            if(cu.Other_Charges_Number__c== NULL){
               cuForInsert.add(cu); 
            }
        }
      
        if(cuForInsert.size()!=0){
          //populateOtherChargesValueOnUnit(cuForInsert);
        }
        populateAgencyEmail(this.recordNewList);
        //convertAmountToWords();
        populateDLPStartDateANDEndDate();
    }

    public void AfterInsertEvent(){
        //convertAmountToWords();//added because no id in before insert method failing 
      populateDueDatesOnSalesBooking();
      //createTokenInvoice();
    }

    public void BeforeUpdateEvent(){
        system.debug('Inside BeforeUpdateEvent');
        List<Customer_Unit__c> cuForUpdate=new List<Customer_Unit__c>();
        for(Customer_Unit__c cu: this.recordNewMap.values() ){
            if(cu.Unit_Price_Number__c != this.recordOldMap.get(cu.Id).Unit_Price_Number__c){
               
                cuForUpdate.add(cu);
            }
        }

        if(cuForUpdate.size()!=0){
         // populateOtherChargesValueOnUnit(cuForUpdate);
        }
        populateAgencyEmail(this.recordNewList);
       // convertAmountToWords();
        populateDLPStartDateANDEndDate();
    }
    
   
    public void convertAmountToWords(){
      try{
        set<Id> cuSbIds = new set<Id>();
        for(Customer_Unit__c cu : recordNewList){
            if(cu.Selling_Price_Number__c != null && (recordOldMap == null || recordOldMap.get(cu.Id).Selling_Price_Number__c != cu.Selling_Price_Number__c)){
               cuSbIds.add(cu.Sales_Booking__c);
            }
        }
        Map<Id,Sales_Booking__c> sbMap = new Map<Id, Sales_Booking__c>([SELECT Id, Project__r.Country__c FROM Sales_Booking__c WHERE Id IN : cuSbIds]);
       	system.debug('@@sbMap  :'+sbMap);
        if(sbMap != null && sbMap.values().size()>0){
            for(Customer_Unit__c cu : recordNewList){
                Decimal amount = cu.Selling_Price_Number__c;
                String sellingPriceInWords = CommonUtility.convertAmountIntoWords(amount,sbMap.get(cu.Sales_Booking__c).Project__r.Country__c);
                system.debug('@@Selling Price in words :'+sellingPriceInWords);
                cu.Selling_price_in_words__c = sellingPriceInWords;
            }
        }
      }catch(Exception e){
        system.debug('error at class => customerUnitHanler in method =>convertAmountToWords at line number => ' + e.getLineNumber());
      }
    }

    public void populateAgencyEmail(List<Customer_Unit__c> customerUnits) {

      try{

      
        List<Id> salesBookingIds= new List<Id>();
        Map<id, string> salesBookingAgentEmailMap = new Map<id,string>();
        for(Customer_Unit__c customerUnit: customerUnits){
          salesBookingIds.add(customerUnit.Sales_Booking__c);
        } 

        for(Sales_Booking__c salesBooking: [SELECT Id, Agency__r.Company_Email__c FROM Sales_Booking__c WHERE Id IN: salesBookingIds]){
          if(salesBooking.Agency__r.Company_Email__c != null){
            salesBookingAgentEmailMap.put(salesBooking.Id,salesBooking.Agency__r.Company_Email__c);
          } 
        }

        for(Customer_Unit__c customerUnit: customerUnits){
          if(salesBookingAgentEmailMap.containsKey(customerUnit.Sales_Booking__c)){
            customerUnit.Agent_Email__c = salesBookingAgentEmailMap.get(customerUnit.Sales_Booking__c);
        }
        }
      }catch(Exception e){
        system.debug('error at class => customerUnitHanler in method =>populateAgencyEmail at line number => ' + e.getLineNumber());
      }
    }
   
    /*public void populateOtherChargesValueOnUnit(List<Customer_Unit__c> customerUnitsForInsert){
 
       List<Id> salesBookingIds= new List<Id>();
       Map<Id, Id> salesBookingIdToProjectIdMap=new Map<Id, Id>();
       Map<Id, List<Other_Charges__c>> projectToOtherChargesMap =new Map<Id, List<Other_Charges__c>>();
       List<Id> projectIds= new List<Id>();

       for(Customer_Unit__c cu: customerUnitsForInsert){
         salesBookingIds.add( cu.Sales_Booking__c);
           
        //    salesBookingIdToProjectIdMap.put(cu.Sales_Booking__c, cu.Sales_Booking__r.Project__c);
        //    projectIds.add(cu.Sales_Booking__r.Project__c);
       } 


    //    System.debug('PROJECT IDS:: '+ projectIds);
    //    System.debug('MAP:: '+salesBookingIdToProjectIdMap);
       for(Sales_Booking__c sb: [SELECT Id, Project__c FROM Sales_Booking__c WHERE Id IN: salesBookingIds]){
            salesBookingIdToProjectIdMap.put(sb.Id, sb.Project__c);
            projectIds.add(sb.Project__c);
       }

       for( Project__c project: [SELECT Id, (SELECT Id, Price_Number__c, Rate__c, Calculation_Type__c from Other_Charges__r ) FROM Project__c WHERE Id IN :projectIds]){
         projectToOtherChargesMap.put(project.Id, project.Other_Charges__r);
       }

       for(Customer_Unit__c cu: customerUnitsForInsert){
        Id projectId =salesBookingIdToProjectIdMap.get(cu.Sales_Booking__c);
        List<Other_Charges__c> otherChargesList = new  List<Other_Charges__c> ();
         otherChargesList= projectToOtherChargesMap.get(projectId);

        Decimal totalPrice=0;
                   if(otherChargesList != null)
        for(Other_Charges__c oc: otherChargesList){
          if( oc.Calculation_Type__c == '% of Basic' && cu.Unit_Price_Number__c!= NULL && oc.Rate__c != NULL){
            totalprice +=(oc.Rate__c / 100) * cu.Unit_Price_Number__c ;
          }else if(oc.Price_Number__c != NULL){
              totalPrice += oc.Price_Number__c;
          }
             
        }

        cu.Other_Charges_Number__c= totalPrice;
       }
    }*/

    //Added by Jhilik
    public void populateDueDatesOnSalesBooking(){
      Set<Id> salesBookingIds = new Set<Id>();
      Set<Id> inventoryIds = new Set<Id>();

      for(Customer_Unit__c cu : recordNewList){
        salesBookingIds.add(cu.Sales_Booking__c);
        inventoryIds.add(cu.Inventory__c);
      }

      Map<Id,Sales_Booking__c> salesBookingRecordsMap = new Map<Id,Sales_Booking__c>([SELECT Id, Booking_Type__c, CreatedDate, Project__c, Project__r.Country__c, Downpayment_Due_Date__c, Token_deposit_due_date__c FROM Sales_Booking__c 
                                                                  WHERE //Booking_Type__c= 'Sale' AND 
                                                                                      Id IN :salesBookingIds]);

      Map<Id,Inventory__c> inventoryRecordsMap = new Map<Id,Inventory__c>([SELECT Id, Building__r.Down_Payment_Timeout_in_days__c, Building__r.Token_Deposit_Timeout_in_hours__c 
                                            FROM Inventory__c WHERE Id IN :inventoryIds]);
      
      Map<String, Timeout_hour__mdt> timeoutMetadataRecords = Timeout_hour__mdt.getAll();
      Integer downpaymentTimeout = 0;
      Integer tokenTimeout = 0;
      System.debug('timeoutMetadataRecords ::::: '+ timeoutMetadataRecords);

      Map<Id, List<Inventory__c>> salesBookingToInventoryListMap = new Map<Id, List<Inventory__c>>();
      for(Customer_Unit__c cu : recordNewList){
        if(inventoryRecordsMap.containsKey(cu.Inventory__c)){
          if(salesBookingToInventoryListMap.containsKey(cu.Sales_Booking__c)){
            salesBookingToInventoryListMap.get(cu.Sales_Booking__c).add(inventoryRecordsMap.get(cu.Inventory__c));
          } else {
            salesBookingToInventoryListMap.put(cu.Sales_Booking__c, new List<Inventory__c>{inventoryRecordsMap.get(cu.Inventory__c)});
          }
        }
      }
      system.debug('salesBookingToInventoryListMap ::::: '+ salesBookingToInventoryListMap);

      List<Sales_Booking__c> salesBookingListToUpdate = new List<Sales_Booking__c>();

      for(Sales_Booking__c salesBookingRec : salesBookingRecordsMap.values()){
        if(!salesBookingToInventoryListMap.isEmpty() && salesBookingToInventoryListMap.containsKey(salesBookingRec.Id) && salesBookingToInventoryListMap.get(salesBookingRec.Id).size() > 0){
          tokenTimeout = (Integer) salesBookingToInventoryListMap.get(salesBookingRec.Id)[0].Building__r.Token_Deposit_Timeout_in_hours__c;
          downpaymentTimeout = (Integer) salesBookingToInventoryListMap.get(salesBookingRec.Id)[0].Building__r.Down_Payment_Timeout_in_days__c;
        } 
        if((tokenTimeout == 0 || tokenTimeout == NULL) && (downpaymentTimeout == 0 || downpaymentTimeout == NULL)){
            for(Timeout_hour__mdt timeoutHour : timeoutMetadataRecords.values()){
                System.debug('timeoutHour.Country__c ::::: '+ timeoutHour.Country__c);
                if(salesBookingRec.Project__c != null && salesBookingRec.Project__r.Country__c != null &&  timeoutHour.Country__c != null && salesBookingRec.Project__r.Country__c == timeoutHour.Country__c){
                    downpaymentTimeout = (Integer) timeoutHour.DownPaymentTimeout_inDays__c;
                    tokenTimeout = (Integer) timeoutHour.TokenTimeout_inHours__c;
                }
            }
        }
        system.debug('downpaymentTimeout ::::: '+ downpaymentTimeout);
        system.debug('tokenTimeout ::::: '+ tokenTimeout);
        if(tokenTimeout != NULL && tokenTimeout != 0){
          salesBookingRec.Token_deposit_due_date__c = salesBookingRec.CreatedDate.addHours(tokenTimeout);
        }
        if(downpaymentTimeout != NULL && downpaymentTimeout != 0){
          salesBookingRec.Downpayment_Due_Date__c = Date.newInstance(salesBookingRec.CreatedDate.year(), salesBookingRec.CreatedDate.month(), salesBookingRec.CreatedDate.day()).addDays(downpaymentTimeout);//(Date) salesBookingRec.CreatedDate.addDays(downpaymentTimeout);
        }
        salesBookingListToUpdate.add(salesBookingRec);
    }

      update salesBookingListToUpdate;
    }

    //Added by Jhilik
    /*public void createTokenInvoice(){
      Set<Id> projectIdSet = new Set<Id>();
      Set<Id> inventoryIdSet = new Set<Id>();
      Map<Id,Bank_Master__c> projectIdToBankMasterMap = new Map<Id,Bank_Master__c>();
      Map<String, Transaction_Type__c> projectIdAndUsageTypeToTransactionTypeMap = new Map<String,Transaction_Type__c>();
      for(Customer_Unit__c cu : recordNewList){
        projectIdSet.add(cu.Project__c);
        inventoryIdSet.add(cu.Inventory__c);
      }
      //Query bank master
      List<Bank_Master__c> bankMasterList = [SELECT Id, Project__c, Account_Type__c FROM Bank_Master__c 
                                                WHERE Account_Type__c= 'Corporate Account' 
                                                AND Project__c IN :projectIdSet];
      for(Bank_Master__c bnkMstr : bankMasterList){
        projectIdToBankMasterMap.put(bnkMstr.Project__c, bnkMstr);
      }
      //Query inventory
      List<Inventory__c> inventoryList = [SELECT Id, Name, Project__c, Usage_Type__c FROM Inventory__c WHERE Id IN :inventoryIdSet];
      
      Map<Id,Customer_Unit__c> customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Project__c, Project__r.Project_Currency__c, Project__r.Country__c, Inventory__c, Inventory__r.Usage_Type__c, 
                                                    Token_Amount_Number__c, Token_Amount_Paid_Number__c, Discount_Amount_Number__c
                                                  FROM Customer_Unit__c 
                                                  WHERE Id IN :recordNewMap.keySet()]);
      //Query Transaction_Type__c
      List<Transaction_Type__c> transactionTypeList = [SELECT Id, Name, Project__c, Usage_Type__c, VAT_Code__c, VAT_Rate__c, Billing_Line__c, Memo_Line_Name__c FROM Transaction_Type__c];
      for(Transaction_Type__c transactionTypeRec : transactionTypeList){
        projectIdAndUsageTypeToTransactionTypeMap.put(transactionTypeRec.Project__c+transactionTypeRec.Usage_Type__c, transactionTypeRec);
      }
      Map<Id,List<Invoice__c>> customerUnitIdToInvoiceListMap = new Map<Id,List<Invoice__c>>();
      List<Invoice__c> invoiceListToInsert = new List<Invoice__c>();
      List<Invoice_Item__c> invoiceItemListToInsert = new List<Invoice_Item__c>();

      for(Customer_Unit__c cu : recordNewList){
        if(customerUnitMap != NULL && customerUnitMap.get(cu.Id) != NULL && customerUnitMap.get(cu.Id).Project__c != NULL
            && customerUnitMap.get(cu.Id).Project__r.Country__c != 'Oman'){
          Invoice__c invoiceRec = new Invoice__c();
          invoiceRec.Invoice_Type__c = 'Invoice';
          invoiceRec.Sales_Booking__c = cu.Sales_Booking__c;
          if(customerUnitMap != NULL && customerUnitMap.get(cu.Id) != NULL && customerUnitMap.get(cu.Id).Project__c != NULL){
            invoiceRec.Bank_Master__c = projectIdToBankMasterMap.get(customerUnitMap.get(cu.Id).Project__c) != NULL ? projectIdToBankMasterMap.get(customerUnitMap.get(cu.Id).Project__c).Id : NULL;
            invoiceRec.Currency__c = customerUnitMap.get(cu.Id).Project__r.Project_Currency__c;
          }
          invoiceRec.Invoice_Description__c = 'Token Amount';
          invoiceRec.Customer_Unit__c = cu.Id;
          invoiceRec.Payment_Term_List__c = 'Immediate';
          invoiceRec.Invoice_Category__c = 'Proforma';

          if(!customerUnitIdToInvoiceListMap.containsKey(cu.Id)){
            customerUnitIdToInvoiceListMap.put(cu.Id, new List<Invoice__c>());
          }
          customerUnitIdToInvoiceListMap.get(cu.Id).add(invoiceRec);
          invoiceListToInsert.add(invoiceRec);
        }
      }
      insert invoiceListToInsert;

      for(Invoice__c inv : invoiceListToInsert){
        Customer_Unit__c customerUnitRecord = customerUnitMap.get(inv.Customer_Unit__c);
        Id inventoryId = customerUnitRecord.Inventory__c;
        System.debug('inventoryId ::::: '+ inventoryId);
        //Inventory__c inventoryRecord = inventoryMap.get(inv.Customer_Unit__r.Inventory__c);
        String key = customerUnitRecord.Project__c + customerUnitRecord.Inventory__r.Usage_Type__c;
        System.debug('key ::::: '+ key);
        Invoice_Item__c invoiceItemRec = new Invoice_Item__c();
        invoiceItemRec.Invoice__c = inv.Id;
        if(projectIdAndUsageTypeToTransactionTypeMap != NULL && projectIdAndUsageTypeToTransactionTypeMap.get(key) != NULL){
          invoiceItemRec.VAT__c = projectIdAndUsageTypeToTransactionTypeMap.get(key).VAT_Rate__c;
        }
        invoiceItemRec.Due_Amount_Number__c = customerUnitRecord.Token_Amount_Number__c;
        invoiceItemRec.Paid_Amount__c = customerUnitRecord.Token_Amount_Paid_Number__c;
        //invoiceItemRec.Discount_Number__c = customerUnitRecord.Discount_Amount_Number__c;
        //invoiceItemRec.Description__c = paymentTermRecordsMap.get(inv.Payment_Term__c).Payment_Milestone_Name__c;
        invoiceItemRec.Item_Type__c = 'Invoice';
        invoiceItemListToInsert.add(invoiceItemRec);
      }
      insert invoiceItemListToInsert;
    }*/


    public static void CreateDocument(List<Id> customerUnitIds) {
      // Query existing Document records related to the receipts
      Document__c document;
      List<Document__c> documents = [SELECT Id, Name,Document_Type__c,Customer_Unit__c,Customer_Unit__r.Id
                                         FROM Document__c 
                                         WHERE Document_Type__c = 'Generated SOA' AND Customer_Unit__c IN :customerUnitIds
                                         ];
      if(documents != null && !documents.isEmpty()){
        document = documents[0];
      }
      uploadDocument(customerUnitIds,document);
      
  }
    @TestVisible
  private static void uploadDocument(List<Id> customerUnitIds, Document__c documentRec) {
      Map<Id, Document__c> customerUnitDocumentMap = new Map<Id, Document__c>();
      Map<Id, ContentVersion> customerUnitContentVersionMap = new Map<Id, ContentVersion>();
      List<Customer_Unit__c> units = [Select Id,Name from Customer_Unit__c where Id IN:customerUnitIds];
      
      for(Customer_Unit__c unit : units) {
          // Generate PDF content
          PageReference pageRef = Page.GenerateSOASamana;
          Blob pdfContent;
          ContentVersion cv;
          pageRef.getParameters().put('id', unit.Id); // Set the ID parameter
          if (!Test.isRunningTest()) {
              pdfContent = pageRef.getContentAsPDF();
          }
          else{
              pdfContent = blob.valueOf('test');
          }
          If(documentRec == null) {

          documentRec = new Document__c();
          documentRec.Customer_Unit__c = unit.Id;
          documentRec.Document_Type__c = 'Generated SOA';
          customerUnitDocumentMap.put(unit.Id, documentRec);
          
          //create Document record and insert file into sharepoint
         /* SharepointIntegrationHelper.fileWrapper wrap = new SharepointIntegrationHelper.fileWrapper();
          
          wrap.VersionData = pdfContent;
          wrap.fileName = unit.Name+'_SOA';
          wrap.fileExtension = 'pdf';
          wrap.DocType = 'Generated SOA';
          // wrap.documentSigned = false;
          wrap.PathOnClient = unit.Name+'_SOA.pdf';
          
          SharepointIntegrationHelper.callSharepointFileCreationEndpoint(JSON.Serialize(wrap),unit.Id,documentRec.Id, 'Customer_Unit__c');
*/
              //Coomented by Arundhati on 11-feb-2025 as we not calling sharepoint integration
        } else {
          
          customerUnitDocumentMap.put(unit.Id, documentRec);
          
          //create Document record and insert file into sharepoint
         /* SharepointIntegrationHelper.fileWrapper wrap = new SharepointIntegrationHelper.fileWrapper();
          
          wrap.VersionData = pdfContent;
          wrap.fileName = unit.Name+'_SOA';
          wrap.fileExtension = 'pdf';
          wrap.DocType = 'Generated SOA';
          // wrap.documentSigned = false;
          wrap.PathOnClient = unit.Name+'_SOA.pdf';
          SharepointIntegrationHelper.callSharepointFileCreationEndpoint(JSON.Serialize(wrap),unit.Id,documentRec.Id, 'Customer_Unit__c');
        */
}

          // Create ContentVersion
          cv = new ContentVersion();
          cv.Title = unit.Name+'_SOA';
          cv.VersionData = pdfContent;
          cv.PathOnClient = unit.Name+'_SOA.pdf';
          //insert cv;
          //customerUnitContentVersionMap.put(unit.Id, cv); // Commented by Vikas to STOP the Insertion of ContentVersion.
      }
      
      if(!customerUnitDocumentMap.keyset().isEmpty() && !customerUnitContentVersionMap.keyset().isEmpty()) {
          //INSERT receiptDocumentMap.values();
          UPSERT customerUnitContentVersionMap.values();
          Map<Id, ContentVersion> newContentVersionMap = new Map<Id, ContentVersion>([SELECT Id, ContentDocumentId
                                                                                      FROM ContentVersion
                                                                                      WHERE Id IN: customerUnitContentVersionMap.values()]);
          List<ContentDocumentLink> contentDocumentLinkInsertList = new List<ContentDocumentLink>();
          for(Id customerUnitId : customerUnitDocumentMap.keyset()) {
              Document__c document = customerUnitDocumentMap.get(customerUnitId);
              ContentVersion contentVerRec = customerUnitContentVersionMap.get(customerUnitId);
              
              ContentDocumentLink cdl = new ContentDocumentLink();
              cdl.ContentDocumentId = newContentVersionMap.get(contentVerRec.Id).ContentDocumentId;
              cdl.LinkedEntityId = document.Id; // Id of the SObject you want to link the PDF to
              cdl.ShareType = 'V'; // 'V' means Viewer Access
              cdl.Visibility = 'AllUsers'; // Set visibility as required
              
              contentDocumentLinkInsertList.add(cdl);
          }
          
          if(!contentDocumentLinkInsertList.isEmpty()) {
              //INSERT contentDocumentLinkInsertList;
          }
      }
  }
  
  public void populateDLPStartDateANDEndDate(){
    for(Customer_Unit__c cu : recordNewList){
      if(cu.Handover_Notice_Sent_Date__c != NULL){
        cu.DLP_Start_Date__c = cu.Handover_Notice_Sent_Date__c.addDays(30);
        cu.DLP_End_Date__c = cu.DLP_Start_Date__c.addDays(365);
      }
    }
  }
}