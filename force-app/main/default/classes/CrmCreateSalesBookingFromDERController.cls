/***********************************************************************************************************
 * Version      Date            Author                  Description
 * ====================================================================================================
 * v1.0         17/DEC/2025     Shafeen                 DP Split Implementation
 * 
 * 
 * 
 * 
 ************************************************************************************************************/
public with sharing class CrmCreateSalesBookingFromDERController {
    public static Id manager = null;
    public static Id vp = null;
    
    @AuraEnabled
    public static Map<String, Object> getInitValues(Id recordId) {
        Map<String, Object> result = new Map<String, Object> { 'success' => false, 'payload' => null, 'error' => false, 'redirectRecordId' => null };
        Deal_Exception_Request__c der;
        try {
            der = [SELECT Id, Lead__c, Lead__r.Name, Account__c, Status__c, Payment_Plan__c, Project__c, OwnerId, createdbyId, Unregistered_Agency__c,Token_Amount_Number__c,Agency__c,
                       (SELECT Id, Inventory__c, Payment_Plan__c, Inventory__r.Unit_Code__c, Inventory__r.Project__c, Inventory__r.Inventory_Status__c, Requested_Price__c, Doscount__c,
                        Unit_Price__c, Furniture_Package__c, List_Price__c 
                        FROM DER_Units__r) FROM Deal_Exception_Request__c WHERE Id = :recordId];
            Boolean unavailableInventory = false;
            for (DER_Units__c itr : der.DER_Units__r) {
                if(String.isNotBlank(itr?.Inventory__r?.Inventory_Status__c) && !(itr.Inventory__r.Inventory_Status__c.equalsIgnoreCase('Available') || itr.Inventory__r.Inventory_Status__c.equalsIgnoreCase('Assigned') )){
                    unavailableInventory = true;
                }
            }
            // Validate DER status
            if (der.Status__c != 'Approved') {
                result.put('success', false);
                result.put('payload', 'Cannot create Sales Booking. Deal Exception Request must be approved first.');
                result.put('error', true);
                return result;
            }
            if(unavailableInventory){
                result.put('success', false);
                result.put('payload', 'One or more units in the DER are already booked..');
                result.put('error', true);
                return result;
            }
            result.put('success', true);
            result.put('payload', '');
            result.put('leadInfo', new Map<String, String>{'Id' => der.Lead__c, 'Name' => der.Lead__r?.Name});
            result.put('projectId', der.Project__c);
        } catch (Exception e) {
            result.put('success', false);
            result.put('payload', e.getMessage());
            result.put('error', true);
        }
        return result;
    }

    @AuraEnabled
    public static Map<String, Object> submitHandler(Id recordId, List<Id> buyerIds) {
        Map<String, Object> result = new Map<String, Object> { 'success' => false, 'payload' => null, 'error' => false, 'redirectRecordId' => null };
        if(buyerIds.isEmpty()) {
            throw new AuraHandledException('Error while creating buyer');
        }
        Savepoint sp = Database.setSavepoint();
        
        try {
            List<User> lstUser = [SELECT Id, Name, Profile.Name, ManagerId, Manager.Profile.Name, Manager.ManagerId, Manager.Manager.Profile.Name FROM User WHERE id =:UserInfo.getUserId() LIMIT 1];
            Id slesperson = null;
            if(lstUser != null && lstUser.size() > 0) {
                slesperson = lstUser[0].Id;
                if(lstUser[0].Profile.Name != null && lstUser[0].Profile.Name == 'Sales Manager') {
                    manager = lstUser[0].Id;  
                    if(lstUser[0].ManagerId != null)  vp = lstUser[0].ManagerId;             
                } else if(lstUser[0].Profile.Name != null && lstUser[0].Profile.Name == 'Sales VP') {
                    manager = lstUser[0].Id;    
                    vp = lstUser[0].Id;            
                } else {
                    if(lstUser[0].ManagerId != null) manager = lstUser[0].ManagerId;    
                    if(lstUser[0].Manager.ManagerId != null) vp = lstUser[0].Manager.ManagerId;
                }
            }

            // Get DER record with related units and gather all necessary fields
            Deal_Exception_Request__c der = [SELECT Id, Lead__c, Account__c, Status__c, Payment_Plan__c, Modified_Payment_Plan_Json__c, OwnerId, createdbyId,DP_Split__c,DP_Split_Percentage__c,Campaign__c,
                                             Unregistered_Agency__c,Token_Amount_Number__c,Agency__c, FTHB__c,Lead__r.LeadSource, //K2
                                              (SELECT Id, Inventory__c, Requested_Price__c, Doscount__c,Payment_Plan__c,Commission_Amount__c, List_Price__c,
                                             Commission_Offered_as_Discount__c,Inventory__r.Gross_Area__c, Unit_Price__c, Furniture_Package__c, Inventory__r.Project__c,Furniture_Package__r.Price__c,Inventory__r.Unit_Type__c,
                                             Furniture_Package__r.VAT_Amount__c,Furniture_Package__r.Name, Inventory__r.Unit_Code__c, Inventory__r.Unit_Name__c, Inventory__r.Token_Amount_Number__c,
                                             Inventory__r.No_of_Bedrooms__c, Inventory__r.Building__c, Inventory__r.Project__r.Anticipated_Completion_Date__c, Inventory__r.Usage_Type__c, Inventory__r.Topology__c, 
                                             Furniture_Payment_Plan_JSON__c //adarsh
                                             FROM DER_Units__r) FROM Deal_Exception_Request__c WHERE Id = :recordId];

            // Validate DER status
            if (der.Status__c != 'Approved') {
                throw new AuraHandledException('Cannot create Sales Booking. Deal Exception Request must be approved first.');
            }

            // Get business hours for SLA calculation
            BusinessHours bh = [SELECT Id FROM BusinessHours WHERE Name = 'UAE Business Hours'];
            Map<String, SB_Mode_of_Payment_SLAs__mdt> modeofPyamentVMeta = TaskUtility.getModeOfPaymentsMetadata();

            // Initialize lists for bulk insertion
            List<Sales_Booking__c> bookingsToInsert = new List<Sales_Booking__c>();
            List<Customer_Unit__c> customerUnitsToInsert = new List<Customer_Unit__c>();
            List<Document__c> documentsToInsert = new List<Document__c>();
            List<Inventory__c> lstInvtobooked = new  List<Inventory__c>();
            // Process each DER unit
            for(DER_Units__c derUnit : der.DER_Units__r) {
                // Create Sales Booking with enhanced fields
                Inventory__c inv = new Inventory__c();
                inv.Id = derUnit.Inventory__c;
                inv.Inventory_Status__c = 'Sold';
                lstInvtobooked.add(inv);
                Sales_Booking__c booking = createSalesBooking(derUnit, der, bh, modeofPyamentVMeta);
                 if(der.FTHB__c || der.Lead__r.LeadSource =='FTHB'){    //K2
                    booking.FTHB__c =true;
                }else{
                    booking.FTHB__c =false;
                }                                                      //K2
                booking.Inventory__c = inv.Id;
                bookingsToInsert.add(booking);
            }

            if (!lstInvtobooked.isEmpty()) {
                update lstInvtobooked;
            }

            if (!bookingsToInsert.isEmpty()) {
                insert bookingsToInsert;
                Map<Id, Set<Id>> derToBookingMap = new Map<Id, Set<Id>>();
                for (Sales_Booking__c sb : bookingsToInsert) {
                    if (sb.Deal_Exception_Request__c != null) {
                        if (!derToBookingMap.containsKey(sb.Deal_Exception_Request__c)) {
                            derToBookingMap.put(sb.Deal_Exception_Request__c, new Set<Id>());
                        }
                        derToBookingMap.get(sb.Deal_Exception_Request__c).add(sb.Id);
                    }
                }

                // Prepare and insert ContentDocumentLinks to SBs
                copyDocsFromDERtoSB(derToBookingMap);

                // Create Customer Units and related records
                Map<Id, Sales_Booking__c> bookingMap = new Map<Id, Sales_Booking__c>(bookingsToInsert);
                Integer index = 0;
                
                Map<Id,List<FurniturePackageHelper.cls_FurniturePP>> furniturePPMapInv = new Map<Id,List<FurniturePackageHelper.cls_FurniturePP>>(); //adarsh | 12-11-2025
                for(DER_Units__c derUnit : der.DER_Units__r) {
                    Sales_Booking__c relatedBooking = bookingsToInsert[index];
                    Customer_Unit__c customerUnit = createCustomerUnit(der, derUnit, relatedBooking);
                    customerUnitsToInsert.add(customerUnit);
                    index++;

                    //adarsh | 12-11-2025
                    if(derUnit.Furniture_Payment_Plan_JSON__c != null){
                        furniturePPMapInv.put(derUnit.Inventory__c,(List<FurniturePackageHelper.cls_FurniturePP>) JSON.deserialize(derUnit.Furniture_Payment_Plan_JSON__c, List<FurniturePackageHelper.cls_FurniturePP>.class));
                    }
                }

                if (!customerUnitsToInsert.isEmpty()) {
                    INSERT customerUnitsToInsert;
                    
                    // Get other charges for all related projects
                    Set<Id> projectIds = new Set<Id>();
                    for(Customer_Unit__c cu : customerUnitsToInsert) {
                        projectIds.add(cu.Project__c);
                    }
                    Map<Id, List<Other_Charges__c>> projectToChargesMap = getOtherCharges(projectIds);
                    
                    // Create Customer Unit Other Charges
                    List<Customer_Unit_Other_Charges__c> allCharges = new List<Customer_Unit_Other_Charges__c>();
                    for(Customer_Unit__c cu : customerUnitsToInsert) {
                        if(projectToChargesMap.containsKey(cu.Project__c)) {
                            System.debug('cu: '+ cu);
                            allCharges.addAll(createCustomerUnitOtherCharges (cu, projectToChargesMap.get(cu.Project__c), cu.Sales_Booking__c));
                        }
                    }
                    
                    if(!allCharges.isEmpty()) {
                        insert allCharges;
                    }

                    List<cls_PaymentPlan> paymentPlansCls = der.Modified_Payment_Plan_Json__c != null ? (List<cls_PaymentPlan>) JSON.deserialize(der.Modified_Payment_Plan_Json__c, List<cls_PaymentPlan>.class) : new List<cls_PaymentPlan>();
                    
                    // Create Selected Payment Plans and Payment Line Items
                    processPaymentPlans(customerUnitsToInsert, paymentPlansCls);

                    //adarsh | 12-11-2025
                    if(furniturePPMapInv != null && !furniturePPMapInv.isEmpty()){
                        FurniturePackageHelper.createFurniturePaymentPlan(customerUnitsToInsert,furniturePPMapInv,false);
                    }
                }

                // Generate URRF documents
                Set<Id> customerUnitIds = new Set<Id>();
                for(Customer_Unit__c cu : customerUnitsToInsert) {
                    customerUnitIds.add(cu.Id);
                }
                DP_Plan_Creator.createDPPlan(customerUnitIds);

                List<CreateBuyersController.BuyerWrapper> buyers = createBuyerWrapper(buyerIds);
                // Update Lead Record Type if needed
                if(der.Lead__c != null) {
                    updateLeadRecordType(der.Lead__c);
                }

                List<Id> SBIds = new List<Id>();

                for (Sales_Booking__c itr : bookingsToInsert) {
                    SBIds.add(itr.Id);
                }
                Boolean iscreateleadwithbuyer = false;
                 Boolean allowAccountCreation = true;
                CreateBuyersController.insertBuyersDataforBulk(buyers, SBIds, iscreateleadwithbuyer,allowAccountCreation);
                CreateDrawloopDoc.createDoc(customerUnitIds, '', '', '', 'URRF');
                result.put('success', true);
                result.put('payload', 'Sales Booking Created Successfully');
                //result.put('leadInfo', new Map<String, String>{'Id' => der.Lead__c, 'Name' => der.Lead__r?.Name});
                result.put('salesbookingId', bookingsToInsert[0].Id);
                result.put('redirectRecordId', bookingsToInsert[0].Id);
            }
        } catch (Exception e) {
            Database.rollback(sp);
            createExceptionRecord(e);
            result.put('success', false);
            result.put('payload', e.getMessage());
            result.put('error', true);
        }
        return result;
    }

    private static void createExceptionRecord(Exception e) {
        try {
            Exception__c exceptionRecord = new Exception__c (
                Details__c = e.getMessage(),
                Log_Type__c = e.getTypeName(),
                Line_Number__c = string.valueOf(e.getLineNumber()),
                Class_Name__c = 'CrmCreateSalesBookingFromDERController',
                Stack_Trace__c = e.getStackTraceString().length() > 131072 ? e.getStackTraceString().substring(0, 131072) : e.getStackTraceString()
            );
            insert exceptionRecord;
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'Error creating Exception__c record: ' + ex.getMessage());
        }
    }
    
    public static List<CreateBuyersController.BuyerWrapper> createBuyerWrapper(List<Id> buyerIds){
        List<Buyer__c> buyerRecords = [
            SELECT Id, Sales_Booking__c, Name, First_Name__c, Last_Name__c, Mobile__c, Country_Code__c, Email__c, Primary_Party__c, Buyer_Type__c, Company__c, Company_Registration_Date__c, Company_Registration_Place__c,
                Ownership_Percentage__c, UAE_Residence__c, Passport_Number__c, Passport_Expiry_Date__c, Emirates_ID_Expiry_Date__c, Visa_Expiry_Date__c, Visa_Number__c, Visa_Issue_Date__c, Emirates_ID__c, Country_of_Residence__c,
                Country_of_Registration__c, First_Name_Arabic__c, Arabic_Last_Name__c, Remarks__c, Trade_License_Expiry_Date__c, Trade_License_Number__c, Authorized_Person_Designation__c, Authorized_Person_Name__c, Nationality__c, Channel__c,
                Platform_Source__c, Medium__c, Date_of_Birth__c, Address_Line_1__c, Address_Line_2__c, Address_Line_1_Arabic__c, Address_Line_2_Arabic__c, City__c, City_Arabic__c, Postal_Code__c, Passport_Issue_Date__c, 
                Company_Trade_License_Registration_Type__c, Middle_Name__c, Middle_Name_In_Arabic__c, Status__c, lead__c
            FROM Buyer__c
            WHERE Id IN :buyerIds
        ];

        List<CreateBuyersController.BuyerWrapper> buyerWrapperResult = new List<CreateBuyersController.BuyerWrapper>();
        for (Buyer__c itr : buyerRecords) {
            CreateBuyersController.BuyerWrapper buyerWrapper = new CreateBuyersController.BuyerWrapper();
            buyerWrapper.Id = itr.Id;
            buyerWrapper.buyerName   = itr.First_Name__c + itr.Last_Name__c; 
            buyerWrapper.firstName = itr.First_Name__c;
            buyerWrapper.lastName = itr.Last_Name__c;
            buyerWrapper.mobile = itr.Mobile__c;
            buyerWrapper.countryCode = itr.Country_Code__c;
            buyerWrapper.email = itr.Email__c;
            buyerWrapper.primaryParty = itr.Primary_Party__c;
            buyerWrapper.buyerType = itr.Buyer_Type__c;
            buyerWrapper.company = itr.Company__c;
            buyerWrapper.companyRegistrationDate = itr.Company_Registration_Date__c;
            buyerWrapper.companyRegistrationPlace = itr.Company_Registration_Place__c;
            buyerWrapper.ownershipPercentage = itr.Ownership_Percentage__c;
            buyerWrapper.uaeResidence = itr.UAE_Residence__c;
            buyerWrapper.passportNumber = itr.Passport_Number__c;
            buyerWrapper.passportExpiryDate = itr.Passport_Expiry_Date__c;
            buyerWrapper.emiratesIdExpiryDate = itr.Emirates_ID_Expiry_Date__c;
            buyerWrapper.visaExpiryDate = itr.Visa_Expiry_Date__c;
            buyerWrapper.visaNumber = itr.Visa_Number__c;
            buyerWrapper.visaIssueDate = itr.Visa_Issue_Date__c;
            buyerWrapper.emirateID = itr.Emirates_ID__c;
            buyerWrapper.countryOfResidence = itr.Country_of_Residence__c;
            buyerWrapper.countryOfRegistration = itr.Country_of_Registration__c;
            buyerWrapper.arabicFirstName = itr.First_Name_Arabic__c;
            buyerWrapper.arabicLastName = itr.Arabic_Last_Name__c;
            buyerWrapper.buyerRemarks = itr.Remarks__c;
            buyerWrapper.buyerTradeLicenseExpiryDate = itr.Trade_License_Expiry_Date__c;
            buyerWrapper.buyerTradeLicenseNumber = itr.Trade_License_Number__c;
            buyerWrapper.buyerAuthorizedPersonDesignation = itr.Authorized_Person_Designation__c;
            buyerWrapper.buyerAuthorizedPersonName = itr.Authorized_Person_Name__c;
            buyerWrapper.buyerNation = itr.Nationality__c;
            buyerWrapper.buyerChanel = itr.Channel__c;
            buyerWrapper.buyerPlatformSource = itr.Platform_Source__c;
            buyerWrapper.buyerMedium = itr.Medium__c;
            buyerWrapper.buyerDob = itr.Date_of_Birth__c;
            buyerWrapper.buyerAddressLine1 = itr.Address_Line_1__c;
            buyerWrapper.buyerAddressLine2 = itr.Address_Line_2__c;
            buyerWrapper.buyerArabicAddLine1 = itr.Address_Line_1_Arabic__c;
            buyerWrapper.buyerArabicAddLine2 = itr.Address_Line_2_Arabic__c;
            buyerWrapper.buyerCity = itr.City__c;
            buyerWrapper.buyerArabicCity = itr.City_Arabic__c;
            buyerWrapper.buyerPostalCode = itr.Postal_Code__c;
            buyerWrapper.passportIssueDate = itr.Passport_Issue_Date__c;
            buyerWrapper.companyRegistrationType = itr.Company_Trade_License_Registration_Type__c;
            buyerWrapper.middleName = itr.Middle_Name__c;
            buyerWrapper.arabicMiddleName = itr.Middle_Name_In_Arabic__c;
            buyerWrapper.leadId = itr.lead__c;
            buyerWrapperResult.add(buyerWrapper);
        }
        return buyerWrapperResult;
    }


    public class cls_PaymentPlans{
        List<cls_PaymentPlan> paymentPlans;
    }

    public class cls_PaymentPlan{
        String installment;
        String dueType;
        Date dueDate;
        Decimal percentage;
        Id paymentMilestone;
        Decimal amount;
        String milestoneId;
    }

    private static Sales_Booking__c createSalesBooking(DER_Units__c derUnit, Deal_Exception_Request__c der, BusinessHours bh, Map<String, SB_Mode_of_Payment_SLAs__mdt> modeofPyamentVMeta) {
        Sales_Booking__c booking = new Sales_Booking__c(
            Sales_Executive_1__c=der.OwnerId!=null ?der.OwnerId:null,
            Sales_Manager__c = manager,
            Head_of_Sales__c = vp,
            Lead__c = der.Lead__c,
            DP_Split_Percentage__c = der.DP_Split_Percentage__c,
            DP_Split__c = der.DP_Split__c,
            Account__c = der.Account__c,
            Deal_Exception_Request__c = der.Id,
            No_of_Booked_Units__c = 1,
            Campaign__c = der.Campaign__c, 
            List_of_Units__c = derUnit.Inventory__r.Unit_Code__c,
            Deal_Submission_Date__c = Date.today(),
            Total_Booking_Amount_Number__c = derUnit.List_Price__c,
            Project__c = derUnit.Inventory__r.Project__c,
            Deal_status__c = 'URRF Sent',
            Payment_plan_Change__c = String.isNotBlank(der.Modified_Payment_Plan_Json__c),
            Agency__c = der.Agency__c,
            Unregistered_Agency_Name__c = der.Unregistered_Agency__c,
            Deal_Type__c = (der.Agency__c != null || String.isNotEmpty(der.Unregistered_Agency__c)) ? 'Indirect Sale':'Direct Sale',
            Commission_Amount__c = derUnit.Commission_Amount__c,
            Commission_Amount_Offered_as_Discount__c = derUnit.Commission_Offered_as_Discount__c,
            Token_Change__c = der.Token_Amount_Number__c != null,
            Reduction_in_price__c = (derUnit.Doscount__c != null && derUnit.Doscount__c > 0),
            Deal_Expired_Date_and_Time__c = System.now().addHours(16)
        );

        // Calculate SLA based on payment mode
        Integer slaMinutes = Samana_Constants.DEFAULT_SLA;
        if(booking.Mode_of_Payment__c != null && modeofPyamentVMeta.containsKey(booking.Mode_of_Payment__c)) {
            slaMinutes = Integer.valueOf(modeofPyamentVMeta.get(booking.Mode_of_Payment__c).SLA__c);
        }
        booking.Token_deposit_due_date__c = BusinessHours.add(bh.Id, System.now(), slaMinutes * 60 * 1000);
        return booking;
    }

    public static void copyDocsFromDERtoSB(Map<Id, Set<Id>> derToBookingMap) {
        List<ContentDocumentLink> derLinks = [SELECT ContentDocumentId, LinkedEntityId, ShareType, Visibility FROM ContentDocumentLink WHERE LinkedEntityId IN :derToBookingMap.keySet()];
        List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
        for (ContentDocumentLink link :derLinks) {
            Id derId = link.LinkedEntityId;
            Set<Id> bookingIds = derToBookingMap.get(derId);
            if (bookingIds != null && !bookingIds.isEmpty()) {
                for (Id bookingId :bookingIds) {
                    linksToInsert.add(new ContentDocumentLink(
                        ContentDocumentId = link.ContentDocumentId,
                        LinkedEntityId = bookingId,
                        ShareType = link.ShareType,
                        Visibility = link.Visibility
                    ));
                }
            }
        }
        if (!linksToInsert.isEmpty()) {
            insert linksToInsert;
        }
    }

    private static Map<Id, List<Other_Charges__c>> getOtherCharges(Set<Id> projectIds) {
        Map<Id, List<Other_Charges__c>> projectToChargesMap = new Map<Id, List<Other_Charges__c>>();
        
        for(Other_Charges__c charge : [
            SELECT Id, Charges_for_CRM__c, CRM_Process__c, Charges_Name__c,
                   Calculation_Type__c, Rate__c,Immediate_Registration_fees__c , Price_Number__c, Project__c,VAT_Percentage__c
            FROM Other_Charges__c
            WHERE Project__c IN :projectIds
            AND Charges_for_CRM__c = false
        ]) {
            if(!projectToChargesMap.containsKey(charge.Project__c)) {
                projectToChargesMap.put(charge.Project__c, new List<Other_Charges__c>());
            }
            projectToChargesMap.get(charge.Project__c).add(charge);
        }
        
        return projectToChargesMap;
    }
    @TestVisible
    private static List<Customer_Unit_Other_Charges__c> createCustomerUnitOtherCharges(
        Customer_Unit__c unit,
        List<Other_Charges__c> otherCharges,
        Id bookingId
    ) {
        List<Customer_Unit_Other_Charges__c> chargesList = new List<Customer_Unit_Other_Charges__c>();
        
        for(Other_Charges__c oc : otherCharges) {
            if(oc.Calculation_Type__c == 'Percentage' || oc.Calculation_Type__c?.contains('%') && oc.Rate__c == null)   continue;
            Decimal chargeAmount = oc.Calculation_Type__c == 'Percentage' || oc.Calculation_Type__c?.contains('%') ? 
                (unit.Selling_Price_Number__c * oc.Rate__c / 100) : oc.Price_Number__c;
                
            Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
                Charges_Name__c = oc.Charges_Name__c,
                Other_Charge__c = oc.Id,
                Immediate_Registration_fees__c = oc.Immediate_Registration_fees__c,
                Amount__c = chargeAmount,
                Type__c = oc.Calculation_Type__c,
                Rate__c = oc.Rate__c,
                VAT_Rate__c = oc.VAT_Percentage__c,
                Sales_Booking__c = bookingId,
                Customer_Unit__c = unit.Id
            );
            charge.Type__c = oc.Calculation_Type__c == 'Amount' ? oc.Calculation_Type__c : 'Percentage';
            chargesList.add(charge);
        }

        //Ferniture Package || Added by adarsh - No other charges needed for Furniture Package | 08-12-2025
        /*if(unit.Furniture_Package__c != null){
            Furniture_Package__c objFP = [Select Id,Name,Price__c,VAT_Amount__c ,VAT__c,Description__c from Furniture_Package__c where Id =: unit.Furniture_Package__c LIMIT 1];
            Customer_Unit_Other_Charges__c charge = new Customer_Unit_Other_Charges__c(
            Charges_Name__c = 'Furniture Pack Invoice',
            Furniture_Package__c = unit.Furniture_Package__c,
            Amount__c = objFP.Price__c ,
            Description__c = objFP.Description__c,
            VAT_Rate__c = objFP.VAT__c ,
            Type__c = 'Amount',
            Sales_Booking__c = bookingId,
            Customer_Unit__c = unit.Id
            ); chargesList.add(charge);
        }*/
        
        
        return chargesList;
    }

    private static Decimal getCUVatRateBasedOnTopology(String topology){
        Decimal vatRate = Decimal.valueOf(Label.Vat_Rate);
        Map<String, Decimal> topologyToPercentageMap = new Map<String, Decimal> { 'Commercial' => vatRate, 'Retail'=> vatRate, 'Commercial Office'=> vatRate };
        Decimal result = 0;
        if(String.isBlank(topology))    return result;
        result = topologyToPercentageMap.get(topology);
        return result != null ? result : 0;
    }

    private static Customer_Unit__c createCustomerUnit( Deal_Exception_Request__c der,DER_Units__c derUnit, Sales_Booking__c booking) {
        Customer_Unit__c unit = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            VAT_Rate__c = getCUVatRateBasedOnTopology(derUnit.Inventory__r.Topology__c),
            Token_Amount_Number__c = der.Token_Amount_Number__c != null?der.Token_Amount_Number__c :derUnit.Inventory__r.Token_Amount_Number__c != null?derUnit.Inventory__r.Token_Amount_Number__c : 40000,
            Inventory__c = derUnit.Inventory__c,
            Gross_Area_Sq_Ft__c = derUnit.Inventory__r.Gross_Area__c, 
            Name = derUnit.Inventory__r.Unit_Name__c,
            Project__c = derUnit.Inventory__r.Project__c,
            No_of_Bedrooms__c = derUnit.Inventory__r.No_of_Bedrooms__c != null ? 
            Integer.valueOf(derUnit.Inventory__r.No_of_Bedrooms__c) : null,
            Unit_Price_Number__c = derUnit.List_Price__c,
            Building__c = derUnit.Inventory__r.Building__c,
            Selling_Price_Number__c = derUnit.Requested_Price__c - derUnit.Commission_Offered_as_Discount__c,
            Discount__c = derUnit.Doscount__c,
            Status__c = 'Under Verification',
            Discount_Amount_Number__c = (derUnit.List_Price__c != null && derUnit.Requested_Price__c != null) ? derUnit.List_Price__c - derUnit.Requested_Price__c : null,
            Payment_Plan__c = derUnit.Payment_Plan__c,
            Furniture_Package__c = derUnit.Furniture_Package__c,
            SPA_Anticipated_Completion_Date__c = derUnit.Inventory__r.Project__r.Anticipated_Completion_Date__c,
            VAT_Usages_Type__c = derUnit.Inventory__r.Usage_Type__c,
            Apartment_Type__c = derUnit.Inventory__r.Topology__c,
            UnitType__c = derUnit.Inventory__r.Unit_Type__c
        );
        unit.VAT_Amount__c = (unit.VAT_Rate__c / 100) * unit.Selling_Price_Number__c;
        return unit;
    }
    @TestVisible
    private static void processPaymentPlans(List<Customer_Unit__c> customerUnits, List<cls_PaymentPlan> paymentPlansCls) {
        // Get milestone metadata
        Map<Id, Decimal> milestoneIdToMilestoneDays = new Map<Id, Decimal>();
        Map<Id, Decimal> milestoneIdToMilestoneMonths = new Map<Id, Decimal>();
        Map<Id, String> milestoneIdToMilestoneName = new Map<Id, String>();
        Map<String, String> milestoneIdToEventType = new Map<String, String>();

        for(Payment_Milestones__c payMS : [SELECT Id, Days__c, Name, Milestone_Event__c, Event_Type__c, Months__c, Percentage__c FROM Payment_Milestones__c]) {
            milestoneIdToEventType.put(payMS.Id, payMS.Event_Type__c);
            milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
            milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
            milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
        }
        Set<Id> PPiDS = new Set<Id>();
        for(Customer_Unit__c cu : customerUnits) {
            PPiDS.add(cu.Payment_Plan__c);
        }
        List<Payment_Plan__c> pps = [SELECT Id, X100_With_ROI__c,Building__c, (SELECT Id, Milestone_Event__c, Installment__c, Percent__c, Due_Type__c,Payment_Milestone__c,Payment_Milestone__r.Milestone_Event__c
                                    FROM Payment_Schedules__r ORDER BY CreatedDate ASC) FROM Payment_Plan__c WHERE Id IN :PPiDS];

        Set<Id> buildingIds = new Set<Id>();
        Map<Id,Payment_Plan__c> mapPPS = new Map<Id,Payment_Plan__c>();
        for(Payment_Plan__c pp : pps){
            mapPPS.put(pp.Id, pp);
            if(pp.Building__c != null) {
                buildingIds.add(pp.Building__c);
            }
        }
        List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();
        Map<Id, Decimal> customerUnitWithVateRate = new Map<Id, Decimal> ();
        Map<Id, Decimal> customerUnitWithSP = new Map<Id, Decimal> ();

        Map<Id, Map<Id, Date>> buildingPercentageMap = PaymentPlanUtil.getContructionMilestones(buildingIds);

        for(Customer_Unit__c cu : customerUnits) {
            // Create Selected Payment Plan
            customerUnitWithVateRate.put(cu.Id, cu.VAT_Rate__c);
            customerUnitWithSP.put(cu.Id, cu.Selling_Price_Number__c);
            Payment_Plan__c pp =  mapPPS.get(cu.Payment_Plan__c);
            Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
                Sales_Booking__c = cu.Sales_Booking__c,
                Customer_Unit__c = cu.Id,
                Payment_Plan__c = cu.Payment_Plan__c,
                Is_Active__c = true,
                Version__c = 1,
                Plan_With_ROI__c = pp.X100_With_ROI__c
            );
            selectedPPList.add(spp);
        }

        
        if(!selectedPPList.isEmpty()) {
            insert selectedPPList;
            
            // Create Payment Line Items and Aggregated Payment Line Items
            List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
            List<Aggregated_Payment_Line_Item__c> aggregatedLineItems = new List<Aggregated_Payment_Line_Item__c>();
           // Map<Id, Map<String, Object>> customerUnitToDPInfo = new Map<Id, Map<String, Object>>();
            
            for(Selected_Payment_Plan__c spp : selectedPPList) {
                //Customer_Unit__c cu = [SELECT Id, Selling_Price_Number__c,VAT_Rate__c, VAT_Amount__c FROM Customer_Unit__c WHERE Id = :spp.Customer_Unit__c];
                
                // Calculate the total amount including VAT
                Decimal totalAmountWithVAT = customerUnitWithSP.get(spp.Customer_Unit__c) ;
                Decimal  vatrate = customerUnitWithVateRate.get(spp.Customer_Unit__c);
                Payment_Plan__c pp =  mapPPS.get(spp.Payment_Plan__c);
                Map<Id, Date> percentageDateMap = pp.Building__c != null ? buildingPercentageMap.get(pp.Building__c) : null;

                // Create line items for each payment plan line item
                if(paymentPlansCls != null && !paymentPlansCls.isEmpty()){
                    for(cls_PaymentPlan itr: paymentPlansCls){
                        Aggregated_Payment_Line_Item__c aggLineItem = new Aggregated_Payment_Line_Item__c(
                            Sales_Booking__c = spp.Sales_Booking__c,
                            Installment__c = itr.installment,
                            Percent__c = itr.percentage,
                            Payment_Milestone__c = itr.paymentMilestone,
                            Due_Type__c = itr.dueType,
                            Version__c = 1,
                            Is_Active__c = true
                        );
                
                        String milestoneName = milestoneIdToMilestoneName.get(itr.paymentMilestone);
                        DateTime createdDate = System.now();
                        String eventType = milestoneIdToEventType.get(itr.paymentMilestone);
                        if (percentageDateMap != null && (eventType.containsIgnoreCase('Percentage') || milestoneName.containsIgnoreCase('On Completion'))){
                            aggLineItem.Payment_Date__c = percentageDateMap.get(itr.paymentMilestone);
                        }else if(milestoneName.containsIgnoreCase('Immediate')) {
                            aggLineItem.Payment_Date__c = System.today();
                        }else if(milestoneName.containsIgnoreCase('Due On')) {
                            if(aggregatedLineItems.isEmpty()) {
                                aggLineItem.Payment_Date__c = System.today().addMonths(1);
                            } else {
                                aggLineItem.Payment_Date__c = aggregatedLineItems[aggregatedLineItems.size()-1].Payment_Date__c.addMonths(1);
                            }
                        }else if(milestoneName.containsIgnoreCase('BOOKING DATE')) {
                            
                            if(eventType.containsIgnoreCase('Months') && milestoneIdToMilestoneMonths.containsKey(itr.paymentMilestone)) {
                                Decimal months = milestoneIdToMilestoneMonths.get(itr.paymentMilestone);
                                aggLineItem.Payment_Date__c = createdDate.addMonths(Integer.valueOf(months)).date();
                            } 
                            else if(eventType.containsIgnoreCase('Days') && milestoneIdToMilestoneDays.containsKey(itr.paymentMilestone)) {
                                Decimal days = milestoneIdToMilestoneDays.get(itr.paymentMilestone);
                                aggLineItem.Payment_Date__c = createdDate.addDays(Integer.valueOf(days)).date();
                            }
                        }
                        
                        aggregatedLineItems.add(aggLineItem);
                        // Create Payment Line Item
                        Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
                            Selected_Payment_Plan__c = spp.Id,
                            Installment__c = itr.installment,
                            Milestone__c = itr.paymentMilestone,
                            Percent__c = itr.percentage,
                            Due_Type__c = itr.dueType,
                            VAT_Rate__c = vatrate,
                            Due_Amount_Number__c = (totalAmountWithVAT * itr.percentage / 100),
                            Payment_Date__c = aggLineItem.Payment_Date__c
                        );
                        paymentLineItems.add(lineItem);
                    }
                }
                else{
                    for(Payment_Schedule__c schedule : pp.Payment_Schedules__r) {
                        // Create Aggregated Payment Line Item
                        Aggregated_Payment_Line_Item__c aggLineItem = new Aggregated_Payment_Line_Item__c( Sales_Booking__c = spp.Sales_Booking__c, Installment__c = schedule.Installment__c, Percent__c = schedule.Percent__c, Payment_Milestone__c = schedule.Payment_Milestone__c, Due_Type__c = schedule.Due_Type__c, Version__c = 1, Is_Active__c = true );
                        
                        String strevent = schedule.Payment_Milestone__r.Milestone_Event__c;
                        // Calculate Payment Date based on milestone type
                        if(milestoneIdToMilestoneName.containsKey(schedule.Payment_Milestone__c)) {
                            String milestoneName = milestoneIdToMilestoneName.get(schedule.Payment_Milestone__c);
                            DateTime createdDate = System.now();
                            
                            if(milestoneName.containsIgnoreCase('Immediate')) {
                                aggLineItem.Payment_Date__c = System.today();
                            } else if(milestoneName.containsIgnoreCase('Due On')) {
                                if(aggregatedLineItems.isEmpty()) {
                                    aggLineItem.Payment_Date__c = System.today().addMonths(1);
                                } else {
                                    aggLineItem.Payment_Date__c = aggregatedLineItems[aggregatedLineItems.size()-1]
                                        .Payment_Date__c.addMonths(1);
                                }
                            } else if(milestoneName.containsIgnoreCase('BOOKING DATE')) {
                                String eventType = milestoneIdToEventType.get(schedule.Payment_Milestone__c);
                                
                                if(eventType.containsIgnoreCase('Months') && 
                                   milestoneIdToMilestoneMonths.containsKey(schedule.Payment_Milestone__c)) {
                                    Decimal months = milestoneIdToMilestoneMonths.get(schedule.Payment_Milestone__c);
                                    aggLineItem.Payment_Date__c = createdDate.addMonths(Integer.valueOf(months)).date();
                                }  else if(eventType.containsIgnoreCase('Days') && 
                                       milestoneIdToMilestoneDays.containsKey(schedule.Payment_Milestone__c)) {
                                    Decimal days = milestoneIdToMilestoneDays.get(schedule.Payment_Milestone__c);
                                    aggLineItem.Payment_Date__c = createdDate.addDays(Integer.valueOf(days)).date();
                                }
                            }
                        }
                        aggregatedLineItems.add(aggLineItem);
                        
                        // Create Payment Line Item
                        Payment_Line_Item__c lineItem = new Payment_Line_Item__c(
                            Selected_Payment_Plan__c = spp.Id,
                            Installment__c = schedule.Installment__c,
                            Milestone__c = schedule.Payment_Milestone__c,
                            Percent__c = schedule.Percent__c,
                            Due_Type__c = schedule.Due_Type__c,
                            Due_Amount_Number__c = (totalAmountWithVAT * schedule.Percent__c / 100),
                            VAT_Rate__c = vatrate
                        );
                        paymentLineItems.add(lineItem);
                    }
                }
                
            }
            
            if(!aggregatedLineItems.isEmpty()) {
                INSERT aggregatedLineItems;
                Map<String, Aggregated_Payment_Line_Item__c> installmentToAggregatedId = new Map<String, Aggregated_Payment_Line_Item__c>();
                for(Aggregated_Payment_Line_Item__c ali : aggregatedLineItems) {
                    installmentToAggregatedId.put(ali.Payment_Milestone__c, ali);
                }
                
                for(Payment_Line_Item__c pli : paymentLineItems) {
                    if(installmentToAggregatedId.containsKey(pli.Milestone__c) ) {
                        Aggregated_Payment_Line_Item__c ag = installmentToAggregatedId.get(pli.Milestone__c);
                        pli.Aggregated_Payment_Line_Item__c = ag.Id;
                        pli.Payment_Date__c = ag.Payment_Date__c;
                    }
                }
            }
            
            if(!paymentLineItems.isEmpty()) {
                PaymentPlanUtil.sortAndarrange(paymentLineItems);
                insert paymentLineItems;
            }
            }
        }
    
    private static void updateLeadRecordType(Id leadId) {
        Id businessRT = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get('Business_Lead').getRecordTypeId();
        Id personRT = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get('Person_Lead').getRecordTypeId();
        Lead leadObj = [SELECT Id, Company FROM Lead WHERE Id = :leadId];
        Lead leadToUpdate = new Lead (
            Id = leadObj.Id,
            RecordTypeId = String.isNotBlank(leadObj.Company) ? businessRT : personRT,
            status ='Closed Won', //K1
            Lead_Sub_Status__c =null //K1
        );
        update leadToUpdate;
    }
}