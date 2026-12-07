public class BulkRemedyNoticeBGenerator implements Queueable, Database.AllowsCallouts {
    
     private Map<Id, Termination_Notices__c> noticeIds;

    // Standard constructor for single job execution
    public BulkRemedyNoticeBGenerator(Map<Id, Termination_Notices__c> unitToTer) {
        this.noticeIds = unitToTer;
    }

    public void execute(QueueableContext context) {
        // Correct way to call the static method from an instance method
        generateDocs(this.noticeIds);
    }
    
    public static void generateDocs(Map<Id, Termination_Notices__c> unitToTer) {
        // --- STEP 1: BULK SOQL QUERIES (RUN ONCE) ---
         if (unitToTer == null || unitToTer.isEmpty()) return;

        // Use the parameter 'unitToTer' directly, NOT 'this.noticeIds'
        Set<Id> customerUnitIds = unitToTer.keySet();
        // Query all Customer Units needed
      try { 
        List<Customer_Unit__c> units = [
           SELECT Id,Name,Customer_Code__c,Account__c,Sales_Booking__r.Id,Total_Paid_Installment__c,
                            Account__r.Name,Penalty_Amount__c,Project__c,Project__r.Name,Unit_Type__c,Other_Charges_Number__c,
                            Sales_Booking__r.Existing_Oracle_Sales_Booking_No__c,Sales_Booking__r.Name,Project__r.Seller_Email__c,
                            Outstanding_Admin_Fees__c,Outstanding_Oqood_Fees__c,Outstanding_Other_Charges__c,
                            Outstanding_Furniture_Charges__c,Outstanding_Installment_Amount__c,Total_Outstanding__c,
                           Paid_Installment_Amount__c,Outstanding_Amount_for_Installment__c,Total_Penalty_Amount__c,
                            Sales_Booking__c,Outstanding_Amont__c,Selling_Price_Number__c,Sales_Booking__r.Project__c,
                            Paid_Amount__c,Balance_to_Pay__c,Inventory__r.Unit_Code__c,Sales_Booking__r.Deal_Submission_Date__c,
                           Project__r.Operating_Unit__r.Id, Project__r.Operating_Unit__r.name
                            FROM Customer_Unit__c
            WHERE Id IN :customerUnitIds
        ];
        
        // Use Maps for easy lookups in the loop later
        Map<Id, Customer_Unit__c> unitMap = new Map<Id, Customer_Unit__c>(units);
        Set<Id> salesBookingIds = new Set<Id>();
        Set<Id> operatingUnitIds = new Set<Id>();
        for(Customer_Unit__c u : units) {
            if(u.Sales_Booking__c != null) salesBookingIds.add(u.Sales_Booking__c);
            if(u.Project__r.Operating_Unit__c != null) operatingUnitIds.add(u.Project__r.Operating_Unit__c);
        }

        // Query all Buyers (Filter by all relevant Sales Bookings)
        Map<Id, List<Buyer__c>> buyersByBookingId = new Map<Id, List<Buyer__c>>();
        for (Buyer__c b : [SELECT Id, Buyer_Name__c, Name, First_Name__c, Middle_Name__c, Last_Name__c, Company__c, Email__c,
                              Mobile_Phone__c, First_Name_Arabic__c, Middle_Name_In_Arabic__c, Arabic_Last_Name__c, Address_Line_1__c,
                              Address_Line_2__c, Address_Line_1_Arabic__c, Address_Line_2_Arabic__c, Country_of_Residence__c,Sales_Booking__c,
                              Arabic_Country_of_Residence__c, AllCities__c, City_Arabic__c FROM Buyer__c WHERE Sales_Booking__c IN :salesBookingIds]) {
            if (!buyersByBookingId.containsKey(b.Sales_Booking__c)) {
                buyersByBookingId.put(b.Sales_Booking__c, new List<Buyer__c>());
            }
            buyersByBookingId.get(b.Sales_Booking__c).add(b);
        }

        // Query all Operating Units (Filter by all relevant Op Unit IDs)
        Map<Id, Operating_Units__c> opUnitsMap = new Map<Id, Operating_Units__c>([
            SELECT Id, Legal_Entity_Name__c, Email__c, Address__c, Contact_Number__c, Arabic_Name__c, Business_Unit_Id__c,
                                                              TRN__c FROM Operating_Units__c WHERE Id IN :operatingUnitIds
        ]);
        
        // Query all Receipts/Invoices (using unit IDs as filters, mapping logic similar to buyers if needed)
        // Note: Finding the *last* receipt date requires ordering and processing after query, handled below.
        List<Receipt__c> receipts = [SELECT Id, Receipt_Date__c, Customer_Unit__c FROM Receipt__c WHERE Customer_Unit__c IN :customerUnitIds AND Oracle_Receipt_Status__c ='CLEARED' ORDER BY Receipt_Date__c DESC];
        Map<Id, Receipt__c> latestReceiptMap = new Map<Id, Receipt__c>();
        for(Receipt__c r : receipts) {
            // Because we ordered by DESC, the first time we see a Unit ID, it's the latest receipt
            if(!latestReceiptMap.containsKey(r.Customer_Unit__c)) {
                latestReceiptMap.put(r.Customer_Unit__c, r);
            }
        }
        
        List<Invoice__c> invoices = [SELECT Id, Name, Invoice_Due_Date__c, Customer_Unit__c FROM Invoice__c WHERE Customer_Unit__c IN :customerUnitIds AND Is_Overdued__c = true AND Invoice_Due_Date__c <= LAST_N_DAYS:30 ORDER BY Invoice_Due_Date__c ASC];
        Map<Id, Invoice__c> firstOverdueInvoiceMap = new Map<Id, Invoice__c>();
         for(Invoice__c i : invoices) {
            // Because we ordered by ASC, the first time we see a Unit ID, it's the oldest overdue invoice
            if(!firstOverdueInvoiceMap.containsKey(i.Customer_Unit__c)) {
                firstOverdueInvoiceMap.put(i.Customer_Unit__c, i);
            }
        }

        // --- STEP 2: GENERATE PDFs (Inside the loop, but NO QUERIES) ---
       
        List<ContentVersion> contentVersionsToInsert = new List<ContentVersion>();
        Map<ContentVersion, Termination_Notices__c> tempCvToParentIdMap = new Map<ContentVersion, Termination_Notices__c>();
        Integer index = 0; // Initialize an index counter
        Map<Integer, Id> indexToParentIdMap = new Map<Integer, Id>(); 

        for (Id unitId : customerUnitIds) {
            Customer_Unit__c unitData = unitMap.get(unitId);
            if (unitData == null) continue;
            
            // Collate all related data for this specific ID using our maps
            List<Buyer__c> currentBuyers = buyersByBookingId.get(unitData.Sales_Booking__c);
            Operating_Units__c currentOpUnit = opUnitsMap.get(unitData.Project__r.Operating_Unit__c);
            Receipt__c latestReceipt = latestReceiptMap.get(unitId);
            Invoice__c firstInvoice = firstOverdueInvoiceMap.get(unitId);
            
            // Calculate balPay logic (copied from your original class)
            Decimal balance = unitData.Total_Outstanding__c != null ? unitData.Total_Outstanding__c : 0;
            Decimal currentBalPay = (balance > 10000) ? balance : 0;
            
            // Instantiate the VF Extension class using the NEW constructor and pre-loaded data
            RemedyNoticeExtension vfExtension = new RemedyNoticeExtension(
                unitData, currentBuyers, currentOpUnit, latestReceipt, firstInvoice, currentBalPay
            );

            // Generate the PDF
            Blob contentBlob;
            PageReference pdfPage = Page.RemedyNoticeCategoryB; // Use your actual VF page name
            pdfPage.getParameters().put('id', unitId);
            if(Test.isRunningTest()) {
                contentBlob = Blob.valueOf('test');
            } else {
                contentBlob = pdfPage.getContentAsPDF();
            }
             system.debug('unit data entry');
            system.debug('unit data ' + unitData.name);
            String unitNameActual    = unitData.Name;
            String unitName = unitNameActual.split('\\(')[0].trim(); 
            String projectName = unitData.Project__r.Name; 
            ContentVersion cv = new ContentVersion();
            cv.VersionData = contentBlob;
            cv.Title = 'Default Notice - ' + unitName + ' (' + projectName + ')';
            cv.PathOnClient = 'Default Notice - ' + unitName + ' (' + projectName + ')' + '.pdf';
            cv.FirstPublishLocationId = unitId;
            contentVersionsToInsert.add(cv);
           system.debug('contentVersionsToInsert ' +contentVersionsToInsert );
            
           // Store the ID we want to link to (Termination Notice ID or Unit ID)
           // if(!noticeIds.isEmpty() && noticeIds.containsKey(unitId)) {
                // Link to the Termination Notice ID
               // indexToParentIdMap.put(index, noticeIds.get(unitId).Id); 
           // } else {
                // Link to the Customer Unit ID
                indexToParentIdMap.put(index, unitId);
            //}
            
             index++; 
        }
        
        if (!contentVersionsToInsert.isEmpty()) {
            insert contentVersionsToInsert;
        }
          
          // --- CRITICAL STEP: Query the ContentDocumentIds from the database ---
        Set<Id> contentVersionIds = new Set<Id>();
        for (ContentVersion cv : contentVersionsToInsert) {
            contentVersionIds.add(cv.Id);
        }

        Map<Id, Id> cvIdToCdIdMap = new Map<Id, Id>();
        for (ContentVersion cvQuery : [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersionIds]) {
            cvIdToCdIdMap.put(cvQuery.Id, cvQuery.ContentDocumentId);
        }
        // --- End Critical Step ---
        
        system.debug('indexToParentIdMap ' + indexToParentIdMap);
          List<Termination_Notices__c> tnsToUpdate = new List<Termination_Notices__c>();
          List<ContentDocumentLink> contentDocumentLinksToInsert = new List<ContentDocumentLink>();
          Set<Id> updatedTnIds = new Set<Id>();

          for (Integer i = 0; i < contentVersionsToInsert.size(); i++) {
              system.debug('index ' + i);
                system.debug('indexToParentIdMap ' + indexToParentIdMap.get(i));
            ContentVersion insertedCv = contentVersionsToInsert[i];
            Id parentId = (!indexToParentIdMap.isEmpty() && indexToParentIdMap.containsKey(i))?indexToParentIdMap.get(i):null; // Get the original parent ID using the index
            Id contentDocId = (!cvIdToCdIdMap.isEmpty() && cvIdToCdIdMap.containsKey(insertedCv.Id))? cvIdToCdIdMap.get(insertedCv.Id):null;

            if (parentId != null && contentDocId != null) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = contentDocId; // This ID is now populated by SFDC
                cdl.LinkedEntityId = parentId;    // The correct Parent ID from our map
                cdl.ShareType = 'V';                
                cdl.Visibility = 'AllUsers';
                contentDocumentLinksToInsert.add(cdl);
            } else {
                System.debug('Error: Parent ID was null for ContentVersion ' + insertedCv.Id);
            }
              
              
              /* if (parentId != null && parentId.getSObjectType() == Termination_Notices__c.sObjectType) {
                if (!updatedTnIds.contains(parentId)) {
                    updatedTnIds.add(parentId);
                    tnsToUpdate.add(new Termination_Notices__c(
                        Id = parentId,
                        // Use your actual Checkbox field name here
                        Default_Notice_Generated__c = true 
                    ));
                }
            }*/
              
          }
          
           if (!contentDocumentLinksToInsert.isEmpty()) {
            insert contentDocumentLinksToInsert; 
           }
          
           /* if (!tnsToUpdate.isEmpty()) {
            update tnsToUpdate;
         }*/
      
         } catch (Exception e) {
            //System.debug(LoggingLevel.ERROR, 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString());
            // Optionally, add error logging or send email notification here
            string error = 'Error in batch execution: ' + e.getMessage() + '\n' + e.getStackTraceString()+e.getLineNumber();
            // system.debug(LoggingLevel.DEBUG, error); 
            Exception__c excepRec = new Exception__c();
            excepRec.Class_Name__c='BulkRemedyNoticeBGenerator';
            excepRec.Method_Name__c='execute';
            excepRec.Message__c = error;
            insert excepRec;
            
        }

       
    }
}