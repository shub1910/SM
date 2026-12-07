public class NOCController {

    public String refNo { get; set; }
    public String refNoArabic { get; set; }
    public String unitNumber { get; set; }
    public String projectName { get; set; }
    
    public String DeveloperName { get; set; }
    public String DeveloperNameArabic { get; set; }
    public string projectOperatingUnit {get; set;}
    public String projectNameArabic { get; set; }
    public String projectLocation { get; set; }
    public string projectPlotNo {get; set;}
    public String projectLocationArabic { get; set; }
    public list<Account> SellerDetails {get; set;}
    public list<Account> BuyerDetails {get; set;}
    
    public String sellerName { get; set; }
    public String sellerNameArabic { get; set; }
    public String sellerNationality { get; set; }
    public String sellerNationalityArabic { get; set; }
    public String sellerPassport { get; set; }
    public String sellerEmail { get; set; }
    public String sellerPhone { get; set; }
    
    public String buyerName { get; set; }
    public String buyerNameArabic { get; set; }
    public String buyerNationality { get; set; }
    public String buyerNationalityArabic { get; set; }
    public String buyerPassport { get; set; }
    public String buyerEmail { get; set; }
    public String buyerPhone { get; set; }
     public String SignatureEmail { get; set; }
    
    public String getArabicText() {
        return 'مرحبا بالعالم'; // Example Arabic text
    }
    // Constructor
    public NOCController() {
        //try {
            // Get the Sales Booking ID from the URL parameter
            String CaseId = ApexPages.currentPage().getParameters().get('id');
            this.SignatureEmail = System.Label.SamanaSignatureEmail;
            list<Account> SellerRecords = new list<Account>();
            list<Account> BuyerRecords = new list<Account>();
            
            if(CaseId != null) {
                // Query the Sales_Booking__c record and related Project__c record
                //Sales_Booking__c booking = [SELECT Id,Project__r.Name, Project__r.Address_1__c, Project__r.Plot_Number__c, Project__r.Seller_Name__c, Project__r.Seller_Email__c, Project__r.Operating_unit__r.Name, (SELECT Id, Name FROM Customer_Units__r)FROM Sales_Booking__c WHERE Id = :salesBookingId];
                
                Case caseObj = [SELECT Id, Sales_Booking__c, Sales_Booking__r.Account__c, New_Sales_Booking__c, New_Sales_Booking__r.Account__c,
                                 Sales_Booking__r.Project__r.Master_Developer__c, Sales_Booking__r.Project__r.Name, Sales_Booking__r.Project__r.Address_1__c, Sales_Booking__r.Project__r.Plot_Number__c, Sales_Booking__r.Project__r.Seller_Name__c, Sales_Booking__r.Project__r.Seller_Email__c, Sales_Booking__r.Project__r.Operating_unit__r.Name,  
                                Sales_Booking__r.Project__r.Master_Developer_Arabic__c,  Sales_Booking__r.Project__r.Project_Name_Arabic__c, Sales_Booking__r.Project__r.Master_Developer_Address_Arabic__c 
                                FROM Case WHERE Id =:CaseId];
                
                SellerRecords = [SELECT Id, Name, Nationality__c, Passport_Number__c, PersonEmail, PersonMobilePhone,
                                 Arabic_First_Name__c, Arabic_Last_Name__c, Arabic_Nationality__c 
                                 FROM Account Where Id = :caseObj.Sales_Booking__r.Account__c];
                system.debug('***SellerRecords : ' +SellerRecords);
                
                BuyerRecords = [SELECT Id, Name, Nationality__c, Passport_Number__c, PersonEmail, PersonMobilePhone, 
                                Arabic_First_Name__c, Arabic_Last_Name__c, Arabic_Nationality__c 
                                FROM Account Where Id = :caseObj.New_Sales_Booking__r.Account__c];
                system.debug('***BuyerRecords : ' +BuyerRecords);
                /*refNo = 'SD-' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 3);
                refNoArabic = 'س د-' + String.valueOf(Math.abs(Crypto.getRandomInteger())).substring(0, 3);*/
                
                // Set unit number
                unitNumber = caseObj.Sales_Booking__r.Project__r.Operating_unit__r.Name;
                
                // Set project details
                projectName = caseObj.Sales_booking__r.Project__r.Name;
                projectOperatingUnit = caseObj.Sales_booking__r.Project__r.Operating_unit__r.Name;
                //projectDeveloperID = caseObj.Sales_booking__r.Project__r.Name;
                DeveloperName = caseObj.Sales_Booking__r.Project__r.Master_Developer__c;
                DeveloperNameArabic = caseObj.Sales_booking__r.Project__r.Master_Developer_Arabic__c != null ? caseObj.Sales_booking__r.Project__r.Master_Developer_Arabic__c : translateToArabic(caseObj.Sales_booking__r.Project__r.Master_Developer__c);
                projectNameArabic = caseObj.Sales_booking__r.Project__r.Project_Name_Arabic__c != null ? caseObj.Sales_booking__r.Project__r.Project_Name_Arabic__c : translateToArabic(caseObj.Sales_booking__r.Project__r.Name);
                projectLocation = caseObj.Sales_booking__r.Project__r.Address_1__c;
                projectPlotNo = caseObj.Sales_booking__r.Project__r.Plot_Number__c;
                projectLocationArabic = caseObj.Sales_booking__r.Project__r.Master_Developer_Address_Arabic__c != null ? caseObj.Sales_booking__r.Project__r.Master_Developer_Address_Arabic__c : translateToArabic(caseObj.Sales_booking__r.Project__r.Address_1__c);
                
                SellerDetails = SellerRecords;
                BuyerDetails = BuyerRecords;
                
                // Set seller details
                sellerName = 'Demo';
                /*sellerNameArabic = translateToArabic(caseObj.Sales_booking__r.Project__r.Seller_Name__c);
                sellerNationality = caseObj.Sales_booking__r.Seller_Nationality__c;
                sellerNationalityArabic = translateToArabic(caseObj.Sales_booking__r.Seller_Nationality__c);
                sellerPassport = caseObj.Sales_booking__r.Seller_Passport_Number__c;
                sellerEmail = caseObj.Sales_booking__r.Seller_Email__c;
                sellerPhone = caseObj.Sales_booking__r.Seller_Phone__c;
                
                buyerName = caseObj.Sales_booking__r.Buyer_Name__c;
                buyerNameArabic = translateToArabic(caseObj.Sales_booking__r.Buyer_Name__c);
                buyerNationality = caseObj.Sales_booking__r.Buyer_Nationality__c;
                buyerNationalityArabic = translateToArabic(caseObj.Sales_booking__r.Buyer_Nationality__c);
                buyerPassport = caseObj.Sales_booking__r.Buyer_Passport_Number__c;
                buyerEmail = caseObj.Sales_booking__r.Buyer_Email__c;
                buyerPhone = caseObj.Sales_booking__r.Buyer_Phone__c;
				*/
                
            } else {
                // Set default values if no booking ID is provided
                setDefaultValues();
            }
        //} catch(Exception e) {
            // Handle any exceptions and set default values
            //System.debug('Error in NOCController: ' + e.getMessage());
          //  setDefaultValues();
        //}
    }
    
    // Helper method to set default values
    private void setDefaultValues() {
        refNo = 'SD-191';
        refNoArabic = 'س د-191';
        unitNumber = '2218';
        projectName = 'SAMANA BABARI VIEWS';
        projectNameArabic = 'سمانا براري فيوز';
        projectLocation = 'Wadi Al Safa3';
        projectLocationArabic = 'وادي الصفا 3';
        
        sellerName = 'PAWEL GORNY';
        sellerNameArabic = 'بافل غورني';
        sellerNationality = 'REPUBLIC OF POLAND';
        sellerNationalityArabic = 'جمهورية بولندا';
        sellerPassport = 'EK8144092';
        sellerEmail = 'PAWEL@UTOPOS.NET';
        sellerPhone = '+971558258200';
        
        buyerName = 'GAEL BOVEN';
        buyerNameArabic = 'غايل بوفن';
        buyerNationality = 'BELGIUM';
        buyerNationalityArabic = 'بلجيكا';
        buyerPassport = 'EP956520';
        buyerEmail = 'GBOV@TUTANOTA.COM';
        buyerPhone = '+971561685710';
    }
    
    // Helper method to simulate translation to Arabic
    // In a real implementation, you would use a translation service or custom mapping
    private String translateToArabic(String text) {
        // This is a placeholder. In a real implementation, you would:
        // 1. Use a translation service API
        // 2. Or have a custom mapping for common values
        // 3. Or store both English and Arabic values in your database
        
        // For now, return a placeholder text
        if(text == null) return '';
        
        // Simple mapping for demonstration purposes
        Map<String, String> translations = new Map<String, String>{
            'SAMANA BABARI VIEWS' => 'سمانا براري فيوز',
            'Wadi Al Safa3' => 'وادي الصفا 3',
            'REPUBLIC OF POLAND' => 'جمهورية بولندا',
            'BELGIUM' => 'بلجيكا'
            // Add more translations as needed
        };
        
        return translations.containsKey(text) ? translations.get(text) : text;
    }
}