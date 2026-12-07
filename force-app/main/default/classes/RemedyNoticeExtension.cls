public class RemedyNoticeExtension {
    public Date todayDate { get; set; }
    public Decimal balPay { get; set; }
    public Customer_Unit__c customerUnit {get; set;}
    public Receipt__c rec {get; set;}
    public Invoice__c inv {get; set;}
    public List<Buyer__c> buyerList {get; set;}
    public Operating_Units__c businessUnit {get; set;}
    public String SignatureEmail { get; set; }
    
    public RemedyNoticeExtension(ApexPages.StandardController controller) {
        todayDate = Date.today(); 
        Id recordId = controller.getId();
        this.SignatureEmail = System.Label.SamanaSignatureEmail;
        if (recordId != null) {
            processCustomerUnit(recordId); 
        }
    }
    
    // This constructor accepts ALL necessary pre-queried data maps/objects
    public RemedyNoticeExtension(
        Customer_Unit__c unitData, 
        List<Buyer__c> buyers, 
        Operating_Units__c opsUnit, 
        Receipt__c receipt, 
        Invoice__c invoice,
        Decimal balance
    ) {
        this.todayDate = Date.today();
        this.customerUnit = unitData;
        this.buyerList = buyers;
        this.businessUnit = opsUnit;
        this.rec = receipt;
        this.inv = invoice;
        this.balPay = balance;
        // NO QUERIES ARE RUN HERE.
    }
    
    
    // Shared method to fetch all necessary data
    private void processCustomerUnit(Id unitId) {
        Id customerUnitId;
        String sObjName = unitId.getSObjectType().getDescribe().getName();
        system.debug('sObjName ' + sObjName);
        if (sObjName == 'Customer_Unit__c') {
            // Direct CU call
            customerUnitId = unitId;
        }
        else if (sObjName == 'Termination_Notices__c') {
            // Query to fetch CU from termination notice
            Termination_Notices__c tn = [
                SELECT Id, Customer_Unit__c
                FROM Termination_Notices__c
                WHERE Id = :unitId
                LIMIT 1
            ];
            
            
            customerUnitId = tn.Customer_Unit__c;
        }
        system.debug('customerUnitId ' + customerUnitId);
        if(customerUnitId != null) {
            customerUnit = [SELECT Id,Name,Customer_Code__c,Account__c,Sales_Booking__r.Id,Total_Paid_Installment__c,
                            Account__r.Name,Penalty_Amount__c,Project__c,Project__r.Name,Unit_Type__c,Other_Charges_Number__c,
                            Sales_Booking__r.Existing_Oracle_Sales_Booking_No__c,Sales_Booking__r.Name,Project__r.Seller_Email__c,
                            Outstanding_Admin_Fees__c,Outstanding_Oqood_Fees__c,Outstanding_Other_Charges__c,
                            Outstanding_Furniture_Charges__c,Outstanding_Installment_Amount__c,Total_Outstanding__c,
                            Paid_Installment_Amount__c,Outstanding_Amount_for_Installment__c,Total_Penalty_Amount__c,
                            Sales_Booking__c,Outstanding_Amont__c,Selling_Price_Number__c,Sales_Booking__r.Project__c,
                            Paid_Amount__c,Balance_to_Pay__c,Inventory__r.Unit_Code__c,Sales_Booking__r.Deal_Submission_Date__c,
                            Project__r.Operating_Unit__r.Id, Project__r.Operating_Unit__r.name
                            FROM Customer_Unit__c WHERE Id =:customerUnitId];
            
            
            if(customerUnit != null){
                
                Id salesBooking = customerUnit.Sales_Booking__r.Id;
                Id operating = customerUnit.Project__r.Operating_Unit__c != null?customerUnit.Project__r.Operating_Unit__r.Id:null;
                buyerList =  [SELECT Id, Buyer_Name__c, Name, First_Name__c, Middle_Name__c, Last_Name__c, Company__c, Email__c,Account__r.Email_Address__c,
                              Mobile_Phone__c, First_Name_Arabic__c, Middle_Name_In_Arabic__c, Arabic_Last_Name__c, Address_Line_1__c,
                              Address_Line_2__c, Address_Line_1_Arabic__c, Address_Line_2_Arabic__c, Country_of_Residence__c,
                              Arabic_Country_of_Residence__c, AllCities__c, City_Arabic__c FROM Buyer__c WHERE Sales_Booking__c =: salesBooking and Status__c = 'Active' Order By Primary_Party__c DESC];
                
                List<Operating_Units__c> businessUnitList =  [SELECT Id, Legal_Entity_Name__c, Email__c, Address__c, Contact_Number__c, Arabic_Name__c, Business_Unit_Id__c,
                                                              TRN__c FROM Operating_Units__c WHERE Id =: operating LIMIT 1];
                if(!businessUnitList.isEmpty()) {
                    businessUnit = businessUnitList[0];
                }
                
                List<Receipt__c> recList =  [SELECT Id, Receipt_Date__c FROM Receipt__c WHERE Customer_Unit__c =: customerUnit.Id 
                                             AND Oracle_Receipt_Status__c ='CLEARED' ORDER BY Receipt_Date__c DESC LIMIT 1];
                if(!recList.isEmpty()) {
                    rec = recList[0];
                }
                
                List<Invoice__c> invList =   [SELECT Id, Name, Invoice_Due_Date__c FROM Invoice__c WHERE Customer_Unit__c =: customerUnit.Id 
                                              AND Is_Overdued__c = true AND Invoice_Due_Date__c <= LAST_N_DAYS:30 ORDER BY Invoice_Due_Date__c ASC LIMIT 1];
                if(!invList.isEmpty()) {
                    inv = invList[0];
                }
                
                balPay = 0;
                /* AggregateResult ar = [
SELECT SUM(Balance_to_Pay__c) totalBalance
FROM Payment_Line_Item__c 
WHERE Selected_Payment_Plan__r.Customer_Unit__c = :customerUnit.Id
AND Due_Days__c > 45
AND Selected_Payment_Plan__r.Payment_Plan__r.Name != 'DLD Payment Plan'
];*/
                
                //if (ar != null && ar.get('totalBalance') != null) {
                
                /*Decimal adminBalance = customerUnit.Outstanding_Admin_Fees__c != null?customerUnit.Outstanding_Admin_Fees__c:0;
Decimal oqoodBalance = customerUnit.Outstanding_Oqood_Fees__c != null?customerUnit.Outstanding_Oqood_Fees__c:0;
Decimal otherBalance = customerUnit.Outstanding_Other_Charges__c != null?customerUnit.Outstanding_Other_Charges__c:0;
Decimal furnitureBalance = customerUnit.Outstanding_Furniture_Charges__c != null?customerUnit.Outstanding_Furniture_Charges__c:0;
Decimal penalty = customerUnit.Total_Penalty_Amount__c != null?customerUnit.Total_Penalty_Amount__c:0;
Decimal outstanding = customerUnit.Outstanding_Installment_Amount__c != null?customerUnit.Outstanding_Installment_Amount__c:0;*/
                
                decimal balance = customerUnit.Total_Outstanding__c != null?customerUnit.Total_Outstanding__c:0;
                if(balance > 10000) {
                    balPay = balance;
                }
            }
        }
    }
    
    @AuraEnabled(cacheable = true)
    public static String getVfPageName(String recordId) {
        
        String pageName = '';
        Id recId = Id.valueOf(recordId);
        system.debug('recid ' + recordId);
        system.debug('rec id ' + recId);
        String sObjName = recId.getSObjectType().getDescribe().getName();
        
        if (sObjName == 'Customer_Unit__c') {
            // Direct CU call
            pageName = 'RemedyNoticeCategoryB'; 
        }
        else if (sObjName == 'Termination_Notices__c') {
            pageName = 'RemedyNoticeCategoryBFromTermination'; 
        }
        
        
        return pageName;
    }
    
    
    
    @AuraEnabled
    public static Boolean generateDocument(String recordId) {
        Boolean result = false;
        try {
            // Validate the incoming ID
            Id contextId = Id.valueOf(recordId);
            String sObjName = contextId.getSObjectType().getDescribe().getName();
            
            Id customerUnitId;
            PageReference pdfPage;
            
            // 1. Determine Source and choose the correct Visualforce Page
            if (sObjName == 'Customer_Unit__c') {
                customerUnitId = contextId;
                // Reference the VF page using Page.PageName syntax
                pdfPage = Page.RemedyNoticeCategoryB; 
            } 
            else if (sObjName == 'Termination_Notices__c') {
                // Fetch the lookup to Customer Unit
                Termination_Notices__c tn = [
                    SELECT Id, Customer_Unit__c 
                    FROM Termination_Notices__c 
                    WHERE Id = :contextId 
                    LIMIT 1
                ];
                customerUnitId = tn.Customer_Unit__c;
                // Reference the second VF page
                pdfPage = Page.RemedyNoticeCategoryBFromTermination; 
            } else {
                throw new AuraHandledException('This button is only supported for Customer Units and Termination Notices.');
            }
            
            // 2. Fetch Customer Unit details for File Naming
            Customer_Unit__c cu = [
                SELECT Id, Name, Project__r.Name 
                FROM Customer_Unit__c 
                WHERE Id = :customerUnitId 
                LIMIT 1
            ];
            
            // 3. Setup the PDF Generation
            // Pass the ID of the record the user is currently viewing to the VF page
            pdfPage.getParameters().put('Id', contextId); 
            
            Blob contentBlob;
            if (Test.isRunningTest()) {
                contentBlob = Blob.valueOf('test content');
            } else {
                // getContentAsPDF is considered a callout; ensure this is called from 
                // a standard Aura context or a non-looping transaction
                contentBlob = pdfPage.getContentAsPDF();
            }
            
            // 4. Handle File Naming logic
            String unitNameActual = cu.Name;
            String unitName = unitNameActual.contains('(') ? unitNameActual.split('\\(')[0].trim() : unitNameActual;
            String projectName = cu.Project__r.Name != null ? cu.Project__r.Name : 'Project';
            
            // 5. Create ContentVersion (The File)
            ContentVersion cv = new ContentVersion();
            cv.VersionData = contentBlob;
            cv.Title = 'Default Notice - ' + unitName + ' (' + projectName + ')';
            cv.PathOnClient = cv.Title + '.pdf';
            cv.IsMajorVersion = true;
            insert cv;
            
            // 6. Get the ContentDocumentId created by Salesforce automatically
            cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
            
            // 7. Link the File to the current record (contextId)
            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.ContentDocumentId = cv.ContentDocumentId;
            cdl.LinkedEntityId = customerUnitId; // Links to TN or CU based on where the button was clicked
            cdl.ShareType = 'V'; // Viewer permission
            cdl.Visibility = 'AllUsers';
            insert cdl;
            
            result = true;
        } catch (Exception ex) {
            System.debug('Error in RemedyNoticeController: ' + ex.getMessage() + ' at line ' + ex.getLineNumber());
            // Throwing AuraHandledException allows the UI to show the specific error message
            throw new AuraHandledException('Document Generation Failed: ' + ex.getMessage());
        }
        return result;
    }
    
    
    
}