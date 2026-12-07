public with sharing class InventoryBookingControllerBulk {

    public static final String INVENTORY_STATUS_AVAILABLE = 'Available';
    public static final String INVENTORY_STATUS_RESERVED = 'Reserved';
    public static final String INVENTORY_STATUS_PRE_RESERVED = 'Pre-reserved';
    public static final String DEAL_STATUS_UNDER_APPROVAL = 'Pending Verification';
    public static final String DEAL_STATUS_PRE_RESERVED = 'Pre-reserved';
    public static final String PAYMENT_STATUS_ACTIVE = 'Active';

    @AuraEnabled
    public static Id getSalesOfferFileLink(Id salesOfferId){
        try {
            List<ContentDocumentLink> cdls = [SELECT ContentDocument.Title, ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE ContentDocument.Title LIKE '%Sales%' AND LinkedEntityId =:salesOfferId ORDER BY SystemModstamp DESC];
            if(cdls != null && !cdls.isEmpty()) return cdls[0].ContentDocumentId;
            return null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<BankBranch__c> getBanks() {
        List<BankBranch__c> banksList = [SELECT Id, Name, BankName__c,BranchCode__c,BranchName__c,FusionBanknameID__c,FusionBranchID__c FROM BankBranch__c LIMIT 50000];
        return banksList.isEmpty() ? null : banksList;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getProfileAndAllowedProfiles() {
        Map<String, String> result = new Map<String, String>();
        String userProfile = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;
        String allowedProfiles = Label.Tradein_Profiles; // Fetch custom label value
        result.put('userProfile', userProfile);
        result.put('allowedProfiles', allowedProfiles);
        return result;
    }
    

    @AuraEnabled
    public static List<Project__c> getInventoryData() {
        List<Building__c> buildingList = [SELECT Id, Project__c, (SELECT Id FROM Inventories__r WHERE (Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR (Generic_Inventory__c = TRUE AND Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR ((Inventory_Status__c ='Assigned' AND Is_Under_Approval__c = FALSE AND User__c =:UserInfo.getUserId()))) FROM Building__c WHERE Project__r.Active_Property__c = TRUE];
        System.debug('buildingList ==>'+ JSON.serialize(buildingList));
        Set<String> projectIdSet = new Set<String> ();
        if(!buildingList.isEmpty()) {
            for (Building__c building :buildingList) {
                if(building.Inventories__r.size() > 0) {
                    projectIdSet.add(building.Project__c);
                }
            }
        }
        
        System.debug('projectIdSet ==>'+ JSON.serialize(projectIdSet));
        if(!projectIdSet.isEmpty()) {
            return [SELECT Id, Name FROM Project__c WHERE Id IN:projectIdSet];
        } else {
            return null;
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static String getSalesAdmin() {
        System.debug('test');
        User user = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()];
        if(user.Profile.Name == 'Sales Admin')
            return user.Profile.Name;
        else return null;
    }

    // @AuraEnabled
    // public static List<Building__c> getBuildingRecords(String projectId){
    //     try {
    //         List<Building__c> buildingList = new List<Building__c>();
    //         for(Building__c building : [SELECT Id,Name,Project__c,Building_Code__c, (SELECT Id FROM Inventories__r WHERE (Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR (Generic_Inventory__c = TRUE)) FROM Building__c WHERE Project__c =: projectId]){
    //             if((!building.Inventories__r.isEmpty())) {
    //                 building.Name = (building.Building_Code__c != null) ? building.Name+'-'+building.Building_Code__c : building.Name;
    //                 buildingList.add(building);
    //             }
    //         }
    //         return buildingList;
    //     } catch (Exception e) {
    //         throw new AuraHandledException(e.getMessage());
    //     }
    // }

    @AuraEnabled
    public static List<Building__c> getBuildingRecords(String projectId){
        try {
            System.debug('projectId ==>'+ projectId);
            List<Building__c> buildingList = new List<Building__c>();

            Map<Id, Building__c> buildingMap = new Map<Id, Building__c> ([SELECT Id, Name, Project__c, Building_Code__c FROM Building__c WHERE Project__c =:projectId]);
            System.debug('buildingMap ==>'+ JSON.serialize(buildingMap));

            Set<String> buildingIds = new Set<String> ();
            for(Inventory__c inv :[SELECT Id, Building__c FROM Inventory__c WHERE ((Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR (Generic_Inventory__c = TRUE AND Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR (Inventory_Status__c ='Assigned' AND Is_Under_Approval__c = FALSE AND User__c =:UserInfo.getUserId())) AND Building__c IN :buildingMap.keySet()]) {
                if(!buildingIds.contains(inv.Building__c)) {
                    buildingIds.add(inv.Building__c);
                }
            }

            if(!buildingIds.isEmpty()) {
                for (Building__c building : [SELECT Id, Name, Project__c, Building_Code__c FROM Building__c WHERE Id IN :buildingIds]) {
                    building.Name = (building.Building_Code__c != null) ? building.Name+'-'+building.Building_Code__c : building.Name;
                    buildingList.add(building);
                }
            }
            return buildingList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    //Added By Sujata on 24/10/2024   
    @AuraEnabled(cacheable=true)
    public static List<String> getPicklistValuesDynamically(String inventoryFieldName) {
        List<String> picklistValues = new List<String>();
        try {
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get('Inventory__c');
            Schema.DescribeSObjectResult describeResult = sObjectType.getDescribe();
            Schema.SObjectField sObjectField = describeResult.fields.getMap().get(inventoryFieldName);
            Schema.DescribeFieldResult fieldDescribe = sObjectField.getDescribe();
            for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
                picklistValues.add(entry.getLabel());  
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching picklist values: ' + e.getMessage());
        }
        return picklistValues;
    }

    @AuraEnabled
    public static List<Payment_Plan__c> getPaymentPlan(String buildingId , String projectId){
        List<Payment_Plan__c> paymentList = new List<Payment_Plan__c>();
        for(Payment_Plan__c payment : [SELECT Id,Name FROM Payment_Plan__c WHERE Building__c =: buildingId 
                                        AND project__c =: projectId AND Active__c = true AND End_Date__c >= TODAY]){
            paymentList.add(payment);
        }
        return paymentList;
    }

    @AuraEnabled
    public static void uploadDocumentToRecord(String documentId, String recordId) {
        try {
            // Check for necessary values
            if (String.isEmpty(documentId) || String.isEmpty(recordId)) {
                throw new AuraHandledException('Document ID or Record ID is missing');
            }
            // Create the ContentDocumentLink to link the document to the record
            ContentDocumentLink docLink = new ContentDocumentLink(
                ContentDocumentId = documentId,
                LinkedEntityId = recordId,  // Link the document to the record
                ShareType = 'V',  // Viewer permissions
                Visibility = 'AllUsers'
            );

            insert docLink;
        } catch (Exception e) {
            throw new AuraHandledException('Error linking document: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static void deleteFile(String contentDocumentId) {
        if(contentDocumentId != null){
            List<ContentDocument> docList = [SELECT Id FROM ContentDocument WHERE Id = :contentDocumentId LIMIT 1];
            if(!docList.isEmpty()){
                delete docList;
            }
        }
    }
    
    @AuraEnabled
    public static void addAttachment(String recordId,String docId){
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.LinkedEntityId = recordId;
        cdl.ShareType = 'I';
        cdl.ContentDocumentId = docId;
        INSERT cdl;
    }

    @AuraEnabled
    public static List<Inventory__c> getSelectedInventory(String unitCode){
        try{
            String unitCodeNew = '%'+unitCode+'%';
            system.debug('unitCode ===> ' + unitCode);
            List<Inventory__c> inventory =  [SELECT Id,Name,Saleable_Area_sq_ft__c,Project__r.Name,Project__r.Project_Currency__c ,Unit_Price_Number__c,No_of_Bedrooms__c,Unit_Type__c,Project_Country__c,Token_Amount_Number__c,Building__c,Unit_Code__c,Unit_Name__c,Inventory_Status__c
                                       FROM Inventory__c WHERE Inventory_Status__c =:InventoryBookingControllerBulk.INVENTORY_STATUS_AVAILABLE AND Unit_Code__c LIKE : unitCodeNew];
            return (inventory.size() > 0) ? inventory : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<Inventory__c> getFilteredUnits(String filter, String invStatus){
        user loggedInProfile = [SELECT Profile.Name FROM User WHERE Id =:UserInfo.getUserId()];
        List<Inventory__c> inventoryList = new List<Inventory__c>();
        System.debug('filterWrapper building ==> '+ filter);
        InventoryFilterWrapper filterWrapper = (InventoryFilterWrapper) JSON.deserialize(filter, InventoryFilterWrapper.class);
        System.debug('filterWrapper building ==> '+ filterWrapper);
        String invetoryStatus = InventoryBookingControllerBulk.INVENTORY_STATUS_AVAILABLE;
        String propertyId = filterWrapper.property;
        String buildingId = filterWrapper.building;
        String bedroom = filterWrapper.bedroom;
        String unitType = filterWrapper.unitType;
        String classification = filterWrapper.classification;
        Double startUnitArea = filterWrapper.startUnitArea;
        Double endUnitArea = filterWrapper.endUnitArea;
        Double startPrice = filterWrapper.startPrice;
        Double endPrice = filterWrapper.endPrice;
        String floor = filterWrapper.floor;
        String view = filterWrapper.view;
        Boolean jv_unit = filterWrapper.jv_unit;
        String topology = filterWrapper.topology;
        
         //exclude inventory records associated with Hide_Inventory__c
        Set<Id> excludedInventoryIds = new Set<Id>();
        DateTime currentDateTime = System.now();
        System.debug('currentDateTime ' + currentDateTime);
        for (Hide_Inventory__c hideInv :[SELECT Inventory__c, Due_Date__c, Reason_for_Hiding__c FROM Hide_Inventory__c WHERE User__c =:UserInfo.getUserId()]) {
            if (hideInv.Inventory__c != null && hideInv.Due_Date__c != null && hideInv.Reason_for_Hiding__c != null) {
                if (currentDateTime <= hideInv.Due_Date__c) {
                    excludedInventoryIds.add(hideInv.Inventory__c);
                }
            }
        }
        System.debug('excludedInventoryIds ' + excludedInventoryIds);
        System.debug('**buildingId ' + buildingId);
        System.debug('**topology ' + topology);
        Id currentUserId = UserInfo.getUserId();
        String query = 'SELECT Id, Name, Saleable_Area_sq_ft__c, Gross_Area__c, Classification__c, Parking_slot__c, Project__r.Name, Project__r.Project_Currency__c, Min_Selling_Price__c, Unit_Price_Number__c, No_of_Bedrooms__c, Unit_Type__c, Project_Country__c, Token_Amount_Number__c, Building__c, Unit_Code__c, Unit_Name__c, Inventory_Status__c, Floor__c, Floor__r.name, User__r.Name, User__c, Generic_Inventory__c, Unit_View__c, Is_Convertible__c ';
        query += ' FROM Inventory__c WHERE';
        if(buildingId != null) query += ' Building__c =:buildingId';
        if(buildingId == null && topology != null) query += ' Topology__c =:topology';
        query += ' AND Unit_Price_Number__c != 0 AND Unit_Price_Number__c != NULL AND ((Generic_Inventory__c =TRUE AND Inventory_Status__c =\'Available\' AND Is_Under_Approval__c = FALSE) OR (Inventory_Status__c =\'Assigned\' AND Is_Under_Approval__c = FALSE AND User__c =:currentUserId)) ';
        // query += ' ((Generic_Inventory__c = TRUE AND Inventory_Status__c = \'Available\' AND Is_Under_Approval__c = FALSE) OR (Project__c =:propertyId AND Is_Under_Approval__c = FALSE ';
        if(!excludedInventoryIds.isEmpty()) query += ' AND Id NOT IN :excludedInventoryIds ';
        if (classification != 'none' && String.isNotEmpty(classification)) query += ' AND Classification__c =:classification'; 
        if(bedroom != 'All') query += ' AND No_of_Bedrooms__c =:bedroom ';
        if(startUnitArea != 0) query += ' AND Saleable_Area_sq_ft__c  >=:startUnitArea ';
        if(endUnitArea != 0) query += ' AND Saleable_Area_sq_ft__c  <=:endUnitArea ';
        if(startPrice != 0) query += ' AND Min_Selling_Price__c  >=:startPrice ';
        if(endPrice != 0) query += ' AND Unit_Price_Number__c  <=:endPrice ';
        if(unitType != 'none' && String.isNotEmpty(unitType)) query += ' AND Unit_Type__c  =:unitType ';
        if(String.isNotEmpty(floor) && floor != 'none') query += ' AND floor__c =:floor';
        if(String.isNotEmpty(unitType) && unitType != 'none') query += ' AND Unit_Type__c =:unitType';
        if(String.isNotEmpty(view) && view != 'none') query += ' AND Unit_View__c =:view';
        if(jv_unit != null) query += ' AND is_JV__c =:jv_unit';
        if(buildingId != null && topology != null) query += ' AND topology__c =:topology';
        // query += '))'; 
        query += ' ORDER BY Unit_Price_Number__c ASC,Unit_Code__c ASC ';   //K1
        System.debug('=== query=== '+query);
        for(Inventory__c inv : Database.query(query)){
            inventoryList.add(inv);
        }
        return inventoryList;
    }

    @AuraEnabled
    public static List<Inventory__c> getInventoriesWithBuildings(List<Id> inventoryIds) {
        System.debug('***inventoryIds : ' +inventoryIds);
        if (inventoryIds == null || inventoryIds.isEmpty()) return new List<Inventory__c>();     
        System.debug('***inventoryIds SOQL : ' +[ SELECT Id, Name, Building__c, Building__r.Name FROM Inventory__c WHERE Id IN :inventoryIds ]);   
        return [
            SELECT Id, Name, Building__c, Building__r.Name
            FROM Inventory__c
            WHERE Id IN :inventoryIds
        ];
    }

    @AuraEnabled
    public static selectedInventoriesParentWrapper getSelectedInventoriesData(List<String> selectedInventoriesId, String selectedBuildingId){
        try {
            selectedInventoriesParentWrapper parentWrapper = new selectedInventoriesParentWrapper();
            List<Payment_Plan__c> defaultPlans = new List<Payment_Plan__c>();
            List<Payment_Plan__c> nonDefaultPlans = new List<Payment_Plan__c>();
            List<Payment_Plan__c> ppList = [SELECT Id,Name,Building__c,is_FGR__c, createdDate,Default_Plan__c,Approval_Step_Status__c from Payment_Plan__c where Building__c =: selectedBuildingId AND Active__c = true AND End_Date__c >= TODAY AND Start_Date__c <= TODAY AND is_FGR__c = false ORDER BY createdDate DESC];
            String projectId = [SELECT Id,project__c from Building__c where id =: selectedBuildingId].project__c;
            
            //adarsh
            Map<Id,Furniture_Package__c> fpDataMap = new Map<Id,Furniture_Package__c> ();
            Map<String,List<Furniture_Package__c>> fPOptByTopology = new Map<String,List<Furniture_Package__c>>(); 
            for(Furniture_Package__c fp : [SELECT Id,Unit_Type__c,Name,Price__c,VAT__c,Default__c,Price_After_Discount__c FROM Furniture_Package__c 
                                            WHERE Project__c =:projectId AND Active__c = true order by Default__c asc])
            {
                fpDataMap.put(fp.Id,fp);

                if (!fPOptByTopology.containsKey(fp.Unit_Type__c)) {
                    fPOptByTopology.put(fp.Unit_Type__c, new List<Furniture_Package__c>());
                }

                List<Furniture_Package__c> furniturePackageOptions = fPOptByTopology.get(fp.Unit_Type__c);
                furniturePackageOptions.add(fp);
            }

            for (Payment_Plan__c pp : ppList) {
                if(String.isNotBlank(pp.Approval_Step_Status__c) && pp.Approval_Step_Status__c.containsIgnoreCase('approved')){
                    if (pp.Default_Plan__c) {
                        defaultPlans.add(pp);
                    } else {
                        nonDefaultPlans.add(pp);
                    }
                }
            }
            // Clear the original list
            ppList.clear();
            // Add default plans first
            ppList.addAll(defaultPlans);
            // Add non-default plans next
            ppList.addAll(nonDefaultPlans);
            parentWrapper.selectedBuildingPaymentPlanList = (ppList != null && ppList.size() > 0) ? ppList : null;
            Map<Id, List<Other_Charges__c>> projectToOtherChargesMap =new Map<Id, List<Other_Charges__c>>();
            Map<String,Transaction_Type__c> projectToVatRateMap = new Map <String,Transaction_Type__c>();
            Map<String,Decimal> otherChargesMemoLineNameToVatRate = new Map<String,Decimal>();
            Map<String,Decimal> projectToRegFeesVatRateMap = new Map <String,Decimal>();
            List<selectedInventoriesWrapper> inventoryWrapperList = new List<selectedInventoriesWrapper>();
            //Added the field Immediate_Registration_Fees__c in the other charges wrapper
            for( Project__c project: [SELECT Id, (SELECT Id, Price_Number__c, Rate__c, VAT_Percentage__c, Immediate_Registration_Fees__c,Calculation_Type__c,Charges_Name__c,Default_Flag__c from Other_Charges__r where Default_Flag__c = true  AND Charges_for_CRM__c = false) FROM Project__c]){
                System.debug(project.Id+' <= project: oc size => '+project.Other_Charges__r.size()+' : oc: '+JSON.serialize(projectToOtherChargesMap));
                projectToOtherChargesMap.put(project.Id, project.Other_Charges__r);
            }
            System.debug('projectToOtherChargesMap: '+JSON.serialize(projectToOtherChargesMap));
            for(Transaction_Type__c transactionType : [SELECT Id,Project__c,Usage_Type__c,VAT_Rate__c,Memo_Line_Name__c,Billing_Line__c from Transaction_Type__c where Project__c =: projectId]){
                if( transactionType.Billing_Line__c == 'Installment'){
                    if(!projectToVatRateMap.containsKey(transactionType.Project__c+'-'+transactionType.Usage_Type__c)){
                        projectToVatRateMap.put(transactionType.Project__c+'-'+transactionType.Usage_Type__c , transactionType);
                    }
                }else if(transactionType.Memo_Line_Name__c == 'Registration Fees'){
                    Decimal vatRate = (transactionType.VAT_Rate__c != null) ? transactionType.VAT_Rate__c : 0;
                    projectToRegFeesVatRateMap.put(transactionType.Project__c , vatRate);
                }else if(transactionType.Billing_Line__c != 'Installment' && transactionType.Memo_Line_Name__c != 'Registration Fees' && transactionType.Memo_Line_Name__c != null){
                    if(!otherChargesMemoLineNameToVatRate.containsKey(transactionType.Project__c+'-'+transactionType.Memo_Line_Name__c)){
                        otherChargesMemoLineNameToVatRate.put(transactionType.Project__c+'-'+transactionType.Memo_Line_Name__c , transactionType.VAT_Rate__c);
                    }
                }
                
            }
            List<milestoneWrapper> discountTypeWrapper = new List<milestoneWrapper>();
            List<String> disType = new List<String>{'Percentage','Amount'};
            for(String type : disType){
                milestoneWrapper wrap = new milestoneWrapper();
                wrap.label = type;
                wrap.value = type;
                discountTypeWrapper.add(wrap);
            }
            
            Boolean isApplicableForDiscount = false;
            String userRoleName = [SELECT id,Profile.Name  from user where id =: UserInfo.getUserId()].Profile.Name;
            for(String role : new List<String>{'Head of Sales' , 'Sales Executive' , 'Sales Manager', 'Sales Admin'}){
                if(userRoleName != null && userRoleName.contains(role)){
                    isApplicableForDiscount = true;
                    break;
                }
            }
            Map<Id,Id> inventoryIdToPromotionIdMap = new Map<Id,Id>();
            for(Promotion_Application__c promApp : [SELECT Id,Inventory__c from Promotion_Application__c where Inventory__c IN : selectedInventoriesId]){
                inventoryIdToPromotionIdMap.put(promApp.Inventory__c,promApp.Id);
            }
             // Chnages made by Arundhati on 30-sep-2024 Apartment type field name is changed to Topology and made it as picklist field and changed refrence in code as well
            for(Inventory__c selectedInventory : [SELECT Id,Name,Project__c,Saleable_Area_sq_ft__c,Project__r.Name,Project__r.Anticipated_Completion_Date__c,Project__r.Country__c,Project__r.Project_City__c, Min_Selling_Price__c, Unit_Price_Number__c,No_of_Bedrooms__c,Unit_Type__c,Project_Country__c,Token_Amount_Number__c,Building__c,Unit_Code__c,Unit_Name__c,Applicable_Discoount__c,Topology__c,Usage_Type__c,Inventory_Status__c,Classification__c, Floor__c, Gross_Area__c FROM inventory__c WHERE Id IN : selectedInventoriesId]){
                selectedInventoriesWrapper inventoryWrapper = new selectedInventoriesWrapper();
                List<Other_Charges__c> otherChargesList= projectToOtherChargesMap.get(selectedInventory.Project__c);
                Decimal totalPrice=0;
                String regisType;
                Decimal regisFees = 0;
                Decimal regisPercentage = 0;
                List<OtherChargesWrapper> otherChargesWrapperList = new List<OtherChargesWrapper>();
                if(otherChargesList != null && otherChargesList.size() > 0){
                    for(Other_Charges__c oc: otherChargesList) {
                        if( oc.Calculation_Type__c == '% of Basic' && selectedInventory.Unit_Price_Number__c!= NULL){
                            OtherChargesWrapper chargesWrapper = new OtherChargesWrapper();
                            chargesWrapper.chargesVatPercentage = (oc.VAT_Percentage__c != null) ? oc.VAT_Percentage__c : 0;
                            
                          if(oc.Charges_Name__c == 'Registration Fees'){
                            regisFees = oc.Rate__c != null ? (oc.Rate__c / 100) * selectedInventory.Unit_Price_Number__c : 0 ;
                            regisPercentage = oc.Rate__c != null ? oc.Rate__c : 0;
                          }else{
                            //adding changes only for admin fees
                            chargesWrapper.immediateRegistrationFees = oc.Immediate_Registration_Fees__c;
                            chargesWrapper.chargesId = oc.Id;
                            chargesWrapper.chargesType = 'Percentage';
                            chargesWrapper.chargesName = oc.Charges_Name__c;
                            chargesWrapper.chargesPercentageRate = (oc.Rate__c != null) ? oc.Rate__c : 0;
                            chargesWrapper.chargesVatRate = (otherChargesMemoLineNameToVatRate.containsKey(selectedInventory.Project__c+'-'+oc.Charges_Name__c)) ? otherChargesMemoLineNameToVatRate.get(selectedInventory.Project__c+'-'+oc.Charges_Name__c) : 0;
                            chargesWrapper.chargesAmount = (oc.Rate__c != null) ? (oc.Rate__c / 100) * selectedInventory.Unit_Price_Number__c : 0;
                            if(otherChargesMemoLineNameToVatRate.containsKey(selectedInventory.Project__c+'-'+oc.Charges_Name__c)){
                                chargesWrapper.chargesAmount += (chargesWrapper.chargesAmount/100)*otherChargesMemoLineNameToVatRate.get(selectedInventory.Project__c+'-'+oc.Charges_Name__c);
                            }
                            totalprice +=chargesWrapper.chargesAmount;//(oc.Rate__c / 100) * selectedInventory.Unit_Price_Number__c ;
                            otherChargesWrapperList.add(chargesWrapper);
                          }
                        }     
                        else{
                            OtherChargesWrapper chargesWrapper = new OtherChargesWrapper();
                            chargesWrapper.chargesVatPercentage = (oc.VAT_Percentage__c != null) ? oc.VAT_Percentage__c : 0;
                            if(oc.Charges_Name__c == 'Registration Fees'){
                                regisFees = (oc.Price_Number__c != null) ? oc.Price_Number__c : 0;
                            }else{
                                chargesWrapper.immediateRegistrationFees = oc.Immediate_Registration_Fees__c;//Added by Arundhati on 11-july-2025
                                chargesWrapper.chargesId = oc.Id;
                                chargesWrapper.chargesType = 'Amount';
                                chargesWrapper.chargesName = oc.Charges_Name__c;
                                chargesWrapper.chargesPercentageRate = 0;
                                chargesWrapper.chargesVatRate = (otherChargesMemoLineNameToVatRate.containsKey(selectedInventory.Project__c+'-'+oc.Charges_Name__c)) ? otherChargesMemoLineNameToVatRate.get(selectedInventory.Project__c+'-'+oc.Charges_Name__c) : 0;
                                chargesWrapper.chargesAmount = (oc.Price_Number__c != null) ? oc.Price_Number__c : 0;
                                if(otherChargesMemoLineNameToVatRate.containsKey(selectedInventory.Project__c+'-'+oc.Charges_Name__c)){
                                    chargesWrapper.chargesAmount += (chargesWrapper.chargesAmount/100)*otherChargesMemoLineNameToVatRate.get(selectedInventory.Project__c+'-'+oc.Charges_Name__c);
                                }
                                totalPrice += chargesWrapper.chargesAmount;//(oc.Price_Number__c != null) ? oc.Price_Number__c : 0;
                                otherChargesWrapperList.add(chargesWrapper);
                            }
                        }
                    }
                }
                
                inventoryWrapper.listOfOtherCharges = (otherChargesWrapperList.size() > 0) ? otherChargesWrapperList : null;
                selectedInventory.Unit_Price_Number__c = (selectedInventory.Unit_Price_Number__c != null) ? selectedInventory.Unit_Price_Number__c : 0;
                inventoryWrapper.regisFees = regisFees; 
                inventoryWrapper.regisFeesPercentage = regisPercentage != null ? regisPercentage : 0;
                inventoryWrapper.originalRegisFees = regisFees;
                inventoryWrapper.vatAmount = (projectToVatRateMap.containsKey(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c)) && (selectedInventory.Unit_Price_Number__c != null && projectToVatRateMap.get(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c).VAT_Rate__c != null)  ?  ((selectedInventory.Unit_Price_Number__c * projectToVatRateMap.get(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c).VAT_Rate__c) / 100) : 0;
                inventoryWrapper.vatRate = (projectToVatRateMap.containsKey(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c)) && (projectToVatRateMap.get(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c).VAT_Rate__c != null)  ? (projectToVatRateMap.get(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c).VAT_Rate__c) : 0;
                inventoryWrapper.vatUsageType = (projectToVatRateMap.containsKey(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c)) && (projectToVatRateMap.get(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c).Usage_Type__c != null) ? (projectToVatRateMap.get(selectedInventory.Project__c+'-'+selectedInventory.Usage_Type__c).Usage_Type__c) : '';
                inventoryWrapper.regFeesVatRate = (projectToRegFeesVatRateMap.containsKey(selectedInventory.Project__c)) && (projectToRegFeesVatRateMap.get(selectedInventory.Project__c) != null) ? (projectToRegFeesVatRateMap.get(selectedInventory.Project__c)) : 0;
                inventoryWrapper.regFeesWithVatRate = (inventoryWrapper.regisFees != null && inventoryWrapper.regFeesVatRate != null) ? inventoryWrapper.regisFees + ((inventoryWrapper.regisFees * inventoryWrapper.regFeesVatRate)/100) : inventoryWrapper.regisFees;
                inventoryWrapper.selectedInventory = selectedInventory;
                inventoryWrapper.newTokenAmount = selectedInventory.Token_Amount_Number__c;
                inventoryWrapper.otherCharges = totalPrice;
                inventoryWrapper.discountAmount = 0;//(selectedInventory.Applicable_Discoount__c != null) ? (selectedInventory.Unit_Price_Number__c * selectedInventory.Applicable_Discoount__c)/100 : 0;
                inventoryWrapper.sellingPrice = selectedInventory.Unit_Price_Number__c - inventoryWrapper.discountAmount;
                inventoryWrapper.minsellingPrice = selectedInventory.Min_Selling_Price__c;
                inventoryWrapper.netAmount = inventoryWrapper.sellingPrice + inventoryWrapper.otherCharges + inventoryWrapper.regFeesWithVatRate + inventoryWrapper.vatAmount;// + inventoryWrapper.vatAmount;
                inventoryWrapper.isApplicableForDiscount = !isApplicableForDiscount;
                inventoryWrapper.isApplyBtnDisabled = true;//(isApplicableForDiscount == true && selectedInventory.Applicable_Discoount__c != null) ? false : true;
                inventoryWrapper.isShowInventoryLevelPaymentPlan = false;
                inventoryWrapper.isAppliedDLD = (selectedInventory.Project__r.Country__c == 'United Arab Emirates' && selectedInventory.Project__r.Project_City__c == 'Dubai') ? true : false;
                inventoryWrapper.isDiscountApplied = false;
                inventoryWrapper.isApplicableForPromotion = (inventoryIdToPromotionIdMap.containsKey(selectedInventory.Id)) ? false : true;
                inventoryWrapper.discountType = discountTypeWrapper;

                //adarsh
                List<Map<String, String>> furniturePackageOptions = new List<Map<String, String>>();
                furniturePackageOptions.add(new Map<String, String> { 'label' => '--None--', 'value' => null });
                if(fPOptByTopology.containsKey(selectedInventory.Unit_Type__c)){
                    for(Furniture_Package__c fpData : fPOptByTopology.get(selectedInventory.Unit_Type__c)){
                        furniturePackageOptions.add(new Map<String, String> { 'label' => fpData.Name, 'value' => fpData.Id });
                        if(fpData.Default__c == 'Yes'){
                            inventoryWrapper.selectedFurniture = fpData.Id;
                            inventoryWrapper.selectedFurnitureName = fpData.Name;
                            inventoryWrapper.selectedFurniturePrice = fpData.Price_After_Discount__c;
                            inventoryWrapper.selectedFurnitureVAT = fpData.VAT__c;
                            inventoryWrapper.isFPSelected = true;
                            inventoryWrapper.isFPDisabled = true;
                            break;
                        }else{
                            inventoryWrapper.isFPSelected = false;
                            inventoryWrapper.isFPDisabled = false;
                        }
                        inventoryWrapper.isFPAvailable = true;
                    }
                }else{
                    inventoryWrapper.isFPSelected = false;
                    inventoryWrapper.isFPDisabled = true;
                    inventoryWrapper.isFPAvailable = false;
                }

                inventoryWrapper.fpOptions = furniturePackageOptions;

                inventoryWrapper.discountTypeDefaultValue = 'Percentage';
                inventoryWrapper.discountPercentAndAmountValue = 0;
                inventoryWrapper.defaultTokenAmount = selectedInventory.Token_Amount_Number__c > 0 ? selectedInventory.Token_Amount_Number__c : 0.0;
                inventoryWrapperList.add(inventoryWrapper);
            }
            system.debug('inventories Ids ==> ' + inventoryWrapperList);
            parentWrapper.selectedInventoriesWrapper = inventoryWrapperList;

            parentWrapper.furnitureMap = fpDataMap; //adarsh
            return parentWrapper;
        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
            
        }
    }
    @AuraEnabled
    public static List<milestoneWrapper> getUnitTypes(){
        try {
            //fetching due type of payment schedules
            List<milestoneWrapper> listOfUnitTypesWrapper = new List<milestoneWrapper>();
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Inventory__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Unit_Type__c').keySet()){
                milestoneWrapper unitTypeWrapper = new milestoneWrapper();
                unitTypeWrapper.label = picVal;
                unitTypeWrapper.value = picVal;
                listOfUnitTypesWrapper.add(unitTypeWrapper);
            }
            return listOfUnitTypesWrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<milestoneWrapper> getTopologyOptions(){
        try {
            //fetching due type of payment schedules
            List<milestoneWrapper> listOfTopologyWrapper = new List<milestoneWrapper>();
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Inventory__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Topology__c').keySet()){
                milestoneWrapper topologyWrapper = new milestoneWrapper();
                topologyWrapper.label = picVal;
                topologyWrapper.value = picVal;
                listOfTopologyWrapper.add(topologyWrapper);
            }
            return listOfTopologyWrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<milestoneWrapper> getCriteriaBasedMilestones(String selectedCriteria){
        try {
            //fetching list of mileStones to feed in dropdown
            List<milestoneWrapper> listOfMSWrapper = new List<milestoneWrapper>();
            for(Payment_Milestones__c pms : [select id,name,Milestone_Event__c from Payment_Milestones__c where Type__c =: selectedCriteria AND Active__c = true]){
                milestoneWrapper msWrapper = new milestoneWrapper();
                msWrapper.label = pms.Milestone_Event__c;
                msWrapper.value = pms.Id;
                listOfMSWrapper.add(msWrapper);
            }
            return listOfMSWrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Map<String, List<milestoneWrapper>> getAllActiveMilestones(){
        Map<String, List<milestoneWrapper>>  result = new Map<String, List<milestoneWrapper>> ();

        try {
            for(Payment_Milestones__c pms : [select id,name,Milestone_Event__c,Type__c from Payment_Milestones__c where Active__c = true]){
                milestoneWrapper msWrapper = new milestoneWrapper();
                msWrapper.label = pms.Milestone_Event__c;
                msWrapper.value = pms.Id;

                if(result.containsKey(pms.Type__c)){
                    result.get(pms.Type__c).add(msWrapper);
                }else{
                    result.put(pms.Type__c, new List<milestoneWrapper>{msWrapper});
                }
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<Floor__c> getFloorForBuilding(String buildingId){
        try {
            return [SELECT Id, Name FROM Floor__c WHERE Building__c =:buildingId];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<finalPreviewInventoryDataWrapper> getFinalPreviewInventoriesData(List<Inventory__c> finalInventoryList){
        try {
            Map<Id,Inventory__c> buildingIdToInventoryMap = new Map<Id,Inventory__c>();
            Map<Inventory__c , List<Payment_Plan__c>> inventroryToPaymentPlanMap = new Map<Inventory__c , List<Payment_Plan__c>>();
            List<Id> buildingIds = new List<Id>();
            for(Inventory__c inv : finalInventoryList){
                buildingIds.add(inv.Building__c);
                buildingIdToInventoryMap.put(inv.Building__c,inv);
            }
            List<Payment_Plan__c> paymentPlanList = [SELECT Building__c,Id,Name FROM Payment_Plan__c where Building__c IN : buildingIds AND Active__c = true AND End_Date__c > TODAY ];
            List<finalPreviewInventoryDataWrapper> finalPreviewWrapperList = new List<finalPreviewInventoryDataWrapper>();
            for(Inventory__c inv : finalInventoryList){
                finalPreviewInventoryDataWrapper finalPreviewWrapper = new finalPreviewInventoryDataWrapper();
                List<Payment_Plan__c> ppList = new List<Payment_Plan__c>();
                for(Payment_Plan__c payplan2 : paymentPlanList){
                    if(inv.Building__c == payplan2.Building__c){
                        ppList.add(payplan2);
                    }
                }
                finalPreviewWrapper.inventoryObj = inv;
                finalPreviewWrapper.paymentPlanList = ppList.size() > 0 ? ppList : null;
                finalPreviewWrapperList.add(finalPreviewWrapper);
            }
            /* for(Payment_Plan__c payPlan : paymentPlanList){
                if(buildingIdToInventoryMap.containsKey(payPlan.Building__c)){
                    List<Payment_Plan__c> listOfPP = inventroryToPaymentPlanMap.get(buildingIdToInventoryMap.get(payPlan.Building__c));
                    if(listOfPP == null){
                        listOfPP = new List<Payment_Plan__c>();
                        inventroryToPaymentPlanMap.put(buildingIdToInventoryMap.get(payPlan.Building__c),listOfPP);
                    }
                    inventroryToPaymentPlanMap.get(buildingIdToInventoryMap.get(payPlan.Building__c)).add(payPlan);
                }
            } */
            /* List<finalPreviewInventoryDataWrapper> finalPreviewWrapperList = new List<finalPreviewInventoryDataWrapper>();
            for(Inventory__c inv : finalInventoryList){
                if(inventroryToPaymentPlanMap.containsKey(inv)){
                    finalPreviewInventoryDataWrapper finalPreviewWrapper = new finalPreviewInventoryDataWrapper();
                    finalPreviewWrapper.inventoryObj = inv;
                    finalPreviewWrapper.paymentPlanList = inventroryToPaymentPlanMap.get(inv);
                    finalPreviewWrapperList.add(finalPreviewWrapper);
                }

            } */
           return finalPreviewWrapperList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    public class finalPreviewInventoryDataWrapper{
        @AuraEnabled
        public Inventory__c inventoryObj{get;set;}
        @AuraEnabled
        public List<Payment_Plan__c> paymentPlanList{get;set;}
    }
    
    public class agencyWrapper{
        @AuraEnabled public String agencyId{get;set;}
        @AuraEnabled public String unregistredAgency{get;set;}
        @AuraEnabled public String isAgencyAvailable{get;set;}
    }
        @AuraEnabled(cacheable=true)
        public static User getUserDetails(Id userId) {
            Id currentUserId = UserInfo.getUserId();
            return [SELECT Id, Name, Email, Catogory__c, Profile.Name, UserRole.Name FROM User WHERE Id = :currentUserId LIMIT 1];
        }

    @AuraEnabled
    public static string createSalesBookingUpdated (String leadId, List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> inventoryList,
        InventoryBookingControllerBulk.tokenPaymentDetailsWrapper tokenPaymentDetails, List<CreateBuyersController.BuyerWrapper> listOfBuyers,
        List<InventoryBookingControllerBulk.DealsSplitWrapper> dealSplitDetails,
        List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit> salesExecutiveDealsSplitData,
        Decimal availableDepositedAmount, Id eligibleDiscountId,
        InventoryBookingControllerBulk.agencyWrapper agencyWrapperParam, Boolean iseoipopcheckoff,
        String jvname, String JVMoneyCollectedBy, String JVPayment, String bookingType, String dealType, String fgrRecordId) {
        try {
            Set<String> inventoryIds = new Set<String>();
            for(InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper wrapper :inventoryList) {
                inventoryIds.add(wrapper.inventory.Id);
            }
            
            List<String> unavailableUnits = new List<String> ();

            List<Inventory__c> invenList = DERQueryHelper.getInventories(inventoryIds);
            
            if(invenList.isEmpty()) {
                throw new AuraHandledException('No Inventories Selected');
            } 
            for(Inventory__c inv :invenList) {
                if(!(inv.Inventory_Status__c.containsIgnoreCase('Available') || (inv.Inventory_Status__c.containsIgnoreCase('Assigned') && inv.User__c == UserInfo.getUserId() ))){ 
                    unavailableUnits.add(inv.Unit_Name__c);
                } else {
                    inv.Inventory_Status__c = 'Sold';
                }
            }

            if(unavailableUnits != null && !unavailableUnits.isEmpty()) { 
                throw new AuraHandledException('Some units are no longer available: ' + String.join(unavailableUnits, ', '));
            }

            UPDATE invenList;

            Booking_Batch__c objBB = new Booking_Batch__c();
            insert objBB;
            
            Map<String, Object> params = new Map<String, Object>();
            params.put('dealType',dealType); //adarsh | 27-11-2025
            System.enqueueJob(new BulkBookingQueueableHandler (inventoryList, leadId,objBB.Id, tokenPaymentDetails, listOfBuyers, dealSplitDetails, salesExecutiveDealsSplitData, availableDepositedAmount, 
                                                               eligibleDiscountId, agencyWrapperParam, iseoipopcheckoff, jvname, JVMoneyCollectedBy, JVPayment, fgrRecordId, 0, 20, params));
            return objBB.Id;
        } catch(Exception e) {
            System.debug('Error at line: ' + e.getLineNumber() + ' Message: ' + e.getMessage());
            throw e;
        }
    }
    

    public static List<Customer_Unit_Other_Charges__c> prepareUnitLevelOtherCharges(Customer_Unit__c unit, List<OtherChargesWrapper> otherChargesList){
        List<Customer_Unit_Other_Charges__c> otherChargeList = new List<Customer_Unit_Other_Charges__c>();
        System.debug('otherChargesList=='+otherChargesList);
        for(OtherChargesWrapper oc : otherChargesList){
            Customer_Unit_Other_Charges__c unitOC = new Customer_Unit_Other_Charges__c();
            unitOC.Charges_Name__c = oc.chargesName;
            unitOC.Immediate_Registration_Fees__c=oc.immediateRegistrationFees;//Added by Arundhati on 11-july 2025
            unitOC.Other_Charge__c = oc.chargesId;
            unitOC.Amount__c = oc.chargesAmount;
            unitOC.Type__c = oc.chargesType;
            unitOC.Rate__c = oc.chargesPercentageRate;
            unitOC.VAT_Rate__c = oc.chargesVatRate;
            unitOC.Sales_Booking__c = unit.Sales_Booking__c;
            unitOC.Customer_Unit__c = unit.Id;
            otherChargeList.add(unitOC);
        }
        System.debug('otherChargeList=='+otherChargeList);
        return otherChargeList;
        
    }
    @AuraEnabled
    public static Decimal getDepositeAmount(String eoiId){
        try {
            Decimal amount = [select id,Deposit_Amount__c from EOI__c where id =: eoiId].Deposit_Amount__c;
            return (amount != null) ? amount : 0;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static Decimal getTradeInAmount(Id tradeinId){
        try {
            Decimal amount = [select id,Deposit_Amount__c from Trade_in__c where id =: tradeinId].Deposit_Amount__c;
            return (amount != null) ? amount : 0;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static Decimal discountCheckHandler(Integer discountPercentage, String inventoryId){
        try {
            Map<String,Decimal> rolesToDiscountMap = new Map<String,Decimal>();
            Decimal discountPercent = null;
            Inventory__c inv = [SELECT Id,Name,Head_of_Sales_Discount__c,Sales_Executive_Discount__c,Sales_Manager_Discount__c,Applicable_Discoount__c from inventory__c where id =: inventoryId LIMIT 1];
            if(inv != null){
                rolesToDiscountMap.put('Head of Sales' , inv.Head_of_Sales_Discount__c);
                rolesToDiscountMap.put('Sales Executive' , inv.Sales_Executive_Discount__c);
                rolesToDiscountMap.put('Sales Manager' , inv.Sales_Manager_Discount__c);
            }
            /* for(Inventory__c inv : [SELECT Id,Name,Head_of_Sales_Discount__c,Sales_Executive_Discount__c,Sales_Manager_Discount__c,Applicable_Discoount__c from inventory__c where id =: inventoryId LIMIT 1]){
                rolesToDiscountMap.put('Head of Sales' , inv.Head_of_Sales_Discount__c);
                rolesToDiscountMap.put('Sales Executive' , inv.Sales_Executive_Discount__c);
                rolesToDiscountMap.put('Sales Manager' , inv.Sales_Manager_Discount__c);
            } */
            system.debug('rolesToDiscountMap ==>' + rolesToDiscountMap);
            String userRoleName = [SELECT id,userRole.Name from user where id =: UserInfo.getUserId()].userRole.Name;
            system.debug('discountPercentage ==> '+discountPercentage+' inventoryId ==> ' + inventoryId + ' Logged in user role name ==> ' + userRoleName);
            for(String key : rolesToDiscountMap.keySet()){
                if(userRoleName != null && userRoleName.contains(key)){
                    discountPercent = (discountPercentage<=rolesToDiscountMap.get(key)) ? discountPercentage : rolesToDiscountMap.get(key);
                    break;
                }
            }
            if(discountPercent == null){
                discountPercent = (inv != null && inv.Applicable_Discoount__c != null) ? inv.Applicable_Discoount__c : null;
            }
            return discountPercent;
        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    /*  */
    @AuraEnabled(cacheable=true)
    public static List<userRole> fetchedUserRoles(){
        try {
            return [Select Id, name, parentRoleId from userRole];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        
    }
    @AuraEnabled
    public static List<scheduledPPForSelectedPaymentPlanWrapper> getScheduledPaymentPlans(String paymentPlanId, String selectedBuildingId){
        try {

            //preparing MAP for UI payment scheduled line items milestoneIdToMilestoneDays
            Map<Id,Decimal> milestoneIdToMilestoneDays = new Map<Id,Decimal>();
            Map<Id,Decimal> milestoneIdToMilestoneMonths = new Map<Id,Decimal>();
            Map<Id,String> milestoneIdToMilestoneName = new map<Id,String>();
            Map<String,String> milestoneIdToEventType = new Map<String,String>();
            Map<String,Decimal> milestoneIdToPercentage = new Map<String,Decimal>();
            Map<Id, Date> percentageDateMap = new Map<Id, Date>();
            percentageDateMap = PaymentPlanUtil.getContructionMilestones(selectedBuildingId);
            
            for(Payment_Milestones__c payMS : [select id,Days__c,name,Milestone_Event__c,Event_Type__c,Months__c,Percentage__c from Payment_Milestones__c]){
                milestoneIdToEventType.put(payMS.Id , payMS.Event_Type__c);
                milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
                milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
                milestoneIdToPercentage.put(payMS.Id, payMS.Percentage__c);
            }
            List<scheduledPPForSelectedPaymentPlanWrapper> listOfScheduledPPWrapper = new List<scheduledPPForSelectedPaymentPlanWrapper>();
            Map<Id,String> paymentPlanIdToMilestoneName = new Map<Id,String>();
            Map<Id,String> paymentPlanIdToMilestoneArabicName = new Map<Id,String>();
            List<Payment_Schedule__c> schedulePPList = [SELECT Id,Name,Date__c,Percent__c,Due_Type__c,Installment__c,Payment_Milestone__c,Payment_Milestone__r.Days__c,Payment_Plan__r.Monthly_Installments_Plan__c from Payment_Schedule__c where Payment_Plan__c =: paymentPlanId ORDER By Installment__c];
            
            for(Payment_Schedule__c schedulePP : schedulePPList){
                system.debug('schedulePP ==> ' + JSON.serialize(schedulePP));
                paymentPlanIdToMilestoneName.put(schedulePP.Id , null);
            }
            //preparing map for Schedule payment id to milestone name  
            for(Payment_Milestones__c pm : [select id,name,Milestone_Event_Arabic__c,(SELECT Id from Payment_Schedules__r where Id =: paymentPlanIdToMilestoneName.keySet()) from Payment_Milestones__c]){
                for(Payment_Schedule__c ps : pm.Payment_Schedules__r){
                    if(paymentPlanIdToMilestoneName.containsKey(ps.id)){
                        paymentPlanIdToMilestoneName.put(ps.id , pm.Id);
                        paymentPlanIdToMilestoneArabicName.put(ps.Id,pm.Milestone_Event_Arabic__c);
                    }
                }
            }
            //fetching list of mileStones to feed in dropdown
            List<milestoneWrapper> listOfMSWrapper = new List<milestoneWrapper>();
            for(Payment_Milestones__c pms : [select id,name,Milestone_Event__c from Payment_Milestones__c where Active__c = true]){
                milestoneWrapper msWrapper = new milestoneWrapper();
                msWrapper.label = pms.Milestone_Event__c;
                msWrapper.value = pms.Id;
                listOfMSWrapper.add(msWrapper);
            }
            //fetching due type of payment schedules
            List<milestoneWrapper> listOfDueTypesWrapper = new List<milestoneWrapper>();
            Schema.SObjectType paymentScheduledType = Schema.getGlobalDescribe().get('Payment_Schedule__c');
            for(String picVal : CommonUtility.getPicklistLabelsAndValues(paymentScheduledType , 'Due_Type__c').keySet()){
                milestoneWrapper dueTypeWrapper = new milestoneWrapper();
                dueTypeWrapper.label = picVal;
                dueTypeWrapper.value = picVal;
                listOfDueTypesWrapper.add(dueTypeWrapper);
            }
            Integer indexVal = 0;
            system.debug('schedulePPList ==> '+ schedulePPList);
            Map<String, List<milestoneWrapper>> activeMilestoneMap = getAllActiveMilestones();
            if(activeMilestoneMap == null){
                activeMilestoneMap = new Map<String, List<milestoneWrapper>>();
            }
            System.debug('milestoneIdToMilestoneMonths: '+JSON.serialize(milestoneIdToMilestoneMonths, true));
            for(Payment_Schedule__c schedulePP : schedulePPList) {
                scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new scheduledPPForSelectedPaymentPlanWrapper();
                scheduledPPWrapper.index = indexVal += 1;
                
                // Determine the date based on milestone type
                //String milestoneName = paymentPlanIdToMilestoneName.get(schedulePP.id);
                Date calculatedDate;

                DateTime createdDate = System.now();
                Date todaysDateForAggregated;
                String milestoneName = milestoneIdToMilestoneName.get(schedulePP.Payment_Milestone__c);
                String eventType = milestoneIdToEventType.get(schedulePP.Payment_Milestone__c);


                System.debug('milestoneIdToMilestoneName: '+JSON.serialize(milestoneIdToMilestoneName, true));
                System.debug('schedulePP.Payment_Milestone__c: '+schedulePP.Payment_Milestone__c);
                System.debug('calculatedDate: schedulePP.Due_Type__c : '+schedulePP.Due_Type__c);
                if (schedulePP.Due_Type__c != null && schedulePP.Due_Type__c != '') {
                    // System.debug('calculatedDate: milestoneIdToMilestoneMonths.get('+milestoneName+') : '+((milestoneName.length() == 18 || milestoneName.length() == 15) ?milestoneIdToMilestoneMonths.get(milestoneName) : milestoneIdToMilestoneMonths.get(schedulePP.Payment_Milestone__c)));
                    // System.debug('calculatedDate: milestoneIdToMilestoneDays.get('+milestoneName+') : '+((milestoneName.length() == 18 || milestoneName.length() == 15) ? milestoneIdToMilestoneDays.get(milestoneName) : milestoneIdToMilestoneDays.get(schedulePP.Payment_Milestone__c)));
                if ((eventType != null && eventType.containsIgnoreCase('Percentage') || milestoneName.containsIgnoreCase('On Completion')) && percentageDateMap != null && percentageDateMap.containsKey(schedulePP.Payment_Milestone__c)) {
                    calculatedDate = percentageDateMap.get(schedulePP.Payment_Milestone__c);
                }else if (String.isNotBlank(milestoneName) && milestoneName.containsIgnoreCase('Month') && milestoneIdToMilestoneMonths.containsKey(schedulePP.Payment_Milestone__c)) {
                        System.debug('calculatedDate: if: ');
                        Decimal months = milestoneIdToMilestoneMonths.get(schedulePP.Payment_Milestone__c);
                        calculatedDate = createdDate.addMonths(Integer.valueOf(months)).date();
                        System.debug('calculatedDate: 1 : '+calculatedDate);
                    }
                    else if (String.isNotBlank(milestoneName) && milestoneName.containsIgnoreCase('Day') && milestoneIdToMilestoneDays.containsKey(schedulePP.Payment_Milestone__c)) {
                        System.debug('calculatedDate: elif 1: ');
                        Decimal days = milestoneIdToMilestoneDays.get(schedulePP.Payment_Milestone__c);
                        calculatedDate = createdDate.addDays(Integer.valueOf(days)).date();
                        System.debug('calculatedDate: 2 : '+calculatedDate);
                    }
                    else if (String.isNotBlank(milestoneName) && milestoneName.containsIgnoreCase('Due On')) {
                        System.debug('calculatedDate: elif 2: ');
                        calculatedDate = schedulePP.Date__c != null ? 
                            schedulePP.Date__c : 
                            (todaysDateForAggregated != null ? todaysDateForAggregated.addMonths(1) : null);
                        todaysDateForAggregated = calculatedDate;
                        System.debug('calculatedDate: 3 : '+calculatedDate);
                    }
                    else if (String.isNotBlank(milestoneName) && milestoneName.containsIgnoreCase('Immediate')) {
                        System.debug('calculatedDate: elif 3: ');
                        calculatedDate = System.today();
                        todaysDateForAggregated = calculatedDate;
                        System.debug('calculatedDate: 4 : '+calculatedDate);
                    }else{
                        System.debug('calculatedDate: else 0: ');
                        calculatedDate = schedulePP.Date__c;
                    }
                } else {
                    // Default date based logic
                    calculatedDate = schedulePP.Date__c;
                    System.debug('calculatedDate: 5 : '+calculatedDate);
                }
                System.debug('calculatedDate: '+calculatedDate);
                scheduledPPWrapper.SPDate = calculatedDate;
                scheduledPPWrapper.SPName = schedulePP.Installment__c;
                scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
                scheduledPPWrapper.SPPayment_Milestone = schedulePP.Payment_Milestone__c;
                scheduledPPWrapper.milestoneDays = schedulePP.Payment_Milestone__r.Days__c;
                scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? 
                    schedulePP.Due_Type__c : 'Date Based';
                scheduledPPWrapper.isDisabled = true;
                scheduledPPWrapper.MilestoneArabicName = paymentPlanIdToMilestoneArabicName.get(schedulePP.id);
                scheduledPPWrapper.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? 
                    activeMilestoneMap.get(schedulePP.Due_Type__c):
                    activeMilestoneMap.get('Date Based');
                    /*InventoryBookingControllerBulk.getCriteriaBasedMilestones(schedulePP.Due_Type__c) :*/ 
                    /*InventoryBookingControllerBulk.getCriteriaBasedMilestones('Date Based');*/
                if(scheduledPPWrapper.DueType == 'Date Based'){
                    scheduledPPWrapper.isDateDueType = true;
                    scheduledPPWrapper.isOtherDueType = false;
                }else{
                    scheduledPPWrapper.isDateDueType = false;
                    scheduledPPWrapper.isOtherDueType = true;
                }
                scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                scheduledPPWrapper.isImmediateMilestone = true;
                scheduledPPWrapper.isMonthlyInstallmentPlan = (schedulePP.Payment_Plan__r.Monthly_Installments_Plan__c != null) ? 
                    schedulePP.Payment_Plan__r.Monthly_Installments_Plan__c : false;
                scheduledPPWrapper.isInvoiceGenerated = false;
                listOfScheduledPPWrapper.add(scheduledPPWrapper);
            }
            PaymentPlanUtil.sortAndarrange(listOfScheduledPPWrapper, milestoneIdToMilestoneName);
            Integer sortedIndex = 1;
            for (scheduledPPForSelectedPaymentPlanWrapper wrapper : listOfScheduledPPWrapper) {
                wrapper.index = sortedIndex++;
            }
            system.debug('listOfScheduledPPWrapper ==> '+ listOfScheduledPPWrapper);
            return listOfScheduledPPWrapper;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static string getSelectedMilestonesArabicName(String selectedMilestoneId){
        try {
            return [SELECT Id,Milestone_Event_Arabic__c from Payment_Milestones__c where id =: selectedMilestoneId].Milestone_Event_Arabic__c;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static loggedInUsersManagerAndHOSWrapper getDealSplitsRespectiveUsers(){
        try {
            loggedInUsersManagerAndHOSWrapper wrapper = new loggedInUsersManagerAndHOSWrapper();
            String loggedInUserRole = [SELECT id,UserRole.Name from USER where id =: UserInfo.getUserId()].UserRole.Name;
            Id salesManagerId = [SELECT id,ManagerId from USER where id =: UserInfo.getUserId()].ManagerId;
            wrapper.salesManagerId = (loggedInUserRole != null && loggedInUserRole.containsIgnoreCase('Sales Manager')) ? UserInfo.getUserId() : (salesManagerId != null) ? salesManagerId : null;
            
            String stepOneManagerId = (wrapper.salesManagerId != null) ? [SELECT id,ManagerId from USER where id =: wrapper.salesManagerId].ManagerId : null;
            String stepOneRole = (stepOneManagerId != null) ? [SELECT id,UserRole.Name from USER where id =: stepOneManagerId].UserRole.Name : null;
            wrapper.isSalesDirector = (stepOneRole != null && stepOneRole.containsIgnoreCase('Sales Director')) ? true : false;
            wrapper.salesDirectorId = (wrapper.isSalesDirector) ? [SELECT id,ManagerId from USER where id =: wrapper.salesManagerId].ManagerId : null;
            
            String stepTwoManagerId = (wrapper.salesDirectorId != null) ? [SELECT id,ManagerId from USER where id =: wrapper.salesDirectorId].ManagerId : (wrapper.salesManagerId != null) ? [SELECT id,ManagerId from USER where id =: wrapper.salesManagerId].ManagerId  : null;
            String StepTwoRole = (stepTwoManagerId != null) ? [SELECT id,UserRole.Name from USER where id =: stepTwoManagerId].UserRole.Name : null;//(salesManagerId != null) ? [SELECT id,UserRole.Name from USER where id =: salesManagerId].UserRole.Name : null;
            wrapper.isHOS = (StepTwoRole != null && StepTwoRole.containsIgnoreCase('Head of Sales')) ? true : false;
            wrapper.headOfSalesId = (wrapper.isHOS && wrapper.salesDirectorId != null) ? [SELECT id,ManagerId from USER where id =: wrapper.salesDirectorId].ManagerId  : (wrapper.isHOS && wrapper.salesManagerId != null) ? [SELECT id,ManagerId from USER where id =: wrapper.salesManagerId].ManagerId  : null;
            /* Id headOfSalesId = (salesManagerId != null) ? [SELECT id,ManagerId from USER where id =: salesManagerId].ManagerId : null;
            
            
            wrapper.headOfSalesId = (headOfSalesId != null) ? headOfSalesId : null; */
            wrapper.isPCUser = true;//(loggedinUserRole != null && (loggedinUserRole.containsIgnoreCase('Property Consultant') || loggedinUserRole.containsIgnoreCase('Sales Coordinator') || loggedinUserRole.containsIgnoreCase('Sales Admin'))) ? true : false;
            wrapper.salesExecutiveId = (wrapper.isPCUser) ? [SELECT Id from user where id =: UserInfo.getUserId()].Id : null;
            return wrapper;
        } catch (Exception e) {
            system.debug('line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<PromotionApplicationsWrapper> getAllPromotionApplications(Id projectId, Id buildingId){
        try {
            List<PromotionApplicationsWrapper> PromApplicationsWrapperList = new List<PromotionApplicationsWrapper>();
            for(Promotion_Application__c promotionApp : [SELECT Id,Inventory__c,Promotion__c,Promotion__r.Promotion__c,Promotion__r.Is_Active__c,Promotion__r.Promotion_Type__c,Promotion__r.Discount_Amount__c,Promotion__r.Discount__c from Promotion_Application__c where Project__c =: projectId AND Building__c =: buildingId AND Status__c = 'Active']){
                PromotionApplicationsWrapper promotionAppWrapper = new PromotionApplicationsWrapper();
                promotionAppWrapper.promotionId = promotionApp.Promotion__c;
                promotionAppWrapper.promotion = promotionApp.Promotion__r.Promotion__c;
                promotionAppWrapper.promotionType = promotionApp.Promotion__r.Promotion_Type__c;
                promotionAppWrapper.promotionDiscountAmount = promotionApp.Promotion__r.Discount_Amount__c;
                promotionAppWrapper.promotionDiscountPercentage = promotionApp.Promotion__r.Discount__c;
                promotionAppWrapper.isAppliedPromotion = false;
                PromApplicationsWrapperList.add(promotionAppWrapper);
            }
            return PromApplicationsWrapperList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<OtherChargesWrapper> applyPromotion(Inventory__c inventory ,List<PromotionApplicationsWrapper> listOfPromotions , String promotionToBeUpdateId , String inventoryId , List<OtherChargesWrapper> otherChargesList , Decimal sellingPrice){
        try {
            List<OtherChargesWrapper> listOfOtherCharges = new List<OtherChargesWrapper>();
            if(otherChargesList != null && otherChargesList.size() > 0){
                
                for(PromotionApplicationsWrapper promotionWrapper : listOfPromotions){
                    if(promotionWrapper.promotionId == promotionToBeUpdateId){
                        for(OtherChargesWrapper oc: otherChargesList){
                            if(oc.chargesName == promotionWrapper.promotion && !promotionWrapper.isAppliedPromotion){
                                if(promotionWrapper.promotionType == 'Percentage'){
                                    oc.chargesPercentageRate -= promotionWrapper.promotionDiscountPercentage;
                                    oc.chargesAmount = (oc.chargesPercentageRate / 100) * sellingPrice ;
                                }else{
                                    oc.chargesAmount -= (promotionWrapper.promotionDiscountAmount != null) ? promotionWrapper.promotionDiscountAmount : 0;
                                }
                                listOfOtherCharges.add(oc);
                            }
                            else{
                                listOfOtherCharges.add(oc);
                                /* if( oc.Calculation_Type__c == '% of Basic'  && inventory.Unit_Price_Number__c != null){
                                    totalprice +=(oc.Rate__c / 100) * inventory.Unit_Price_Number__c ;
                                }     
                                else{
                                    totalPrice += (oc.Price_Number__c != null) ? oc.Price_Number__c : 0;
                                } */
                            }
                        }
                    }
                }
            }
            return listOfOtherCharges;
        } catch (Exception e) {
            system.debug('error at line number ==> ' + e.getLineNumber());
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<String> checkSelectedInventoriesStatus(List<String> selectedInventoriesId){
        try {
            List<String> unAvailableInventories = new List<String>();
            for(Inventory__c inv : [SELECT id, Inventory_Status__c, Unit_Name__c, User__c FROM Inventory__c WHERE id IN :selectedInventoriesId]){
                if(!(inv.Inventory_Status__c.containsIgnoreCase('Available') || (inv.Inventory_Status__c.containsIgnoreCase('Assigned') && inv.User__c == UserInfo.getUserId()  ))){
                    unAvailableInventories.add(inv.Unit_Name__c);
                }
            }
            return (unAvailableInventories.size() > 0) ? unAvailableInventories : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    //adarsh
    @AuraEnabled
    public static salesManagersWrapper getSalesManagerDetails(String salesExecutiveId){
        try {
            salesExecutiveId = !String.isBlank(salesExecutiveId) ? salesExecutiveId : UserInfo.getUserId();
            User usr = [SELECT Id,Name,Profile.Name,isActive, Manager.Name,Manager.Profile.Name,Manager.isActive,
                        Manager.Manager.Name,Manager.Manager.Profile.Name,Manager.Manager.IsActive,
                        Manager.Manager.Manager.Name,Manager.Manager.Manager.Profile.Name,Manager.Manager.Manager.IsActive 
                        FROM User WHERE Id =:salesExecutiveId limit 1];
            salesManagersWrapper sManWrap = BookingCreatorConstants.getUserManagerDetails(usr);
            return sManWrap;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    public class salesManagersWrapper{
        @AuraEnabled public String salesManagerName;
        @AuraEnabled public Boolean salesManagerActive;
        @AuraEnabled public String salesVPName;
        @AuraEnabled public Boolean salesVPActive;
        @AuraEnabled public String salesCSOName;
        @AuraEnabled public Boolean salesCSOActive;
        @AuraEnabled public Boolean isSalesExecutiveValid;
    }
    
     @AuraEnabled
    public static void updateRecords(List<Id> eoiIds, Id leadId) {
        try {
            // Update EOI records
            List<EOI__c> eoiRecords = [SELECT Id, Status__c FROM EOI__c WHERE Id IN :eoiIds];
            for (EOI__c eoi : eoiRecords) {
                eoi.Status__c = 'Allocated';
            }
            System.debug('eoiRecords '+ eoiRecords);
            update eoiRecords;

         
            if (leadId != null) {
                Lead leadRecord = [SELECT Id, Lead_Sub_Status__c FROM Lead WHERE Id = :leadId];
                leadRecord.Lead_Sub_Status__c = 'Deal In Progress';
                System.debug('leadRecord '+ leadRecord);
                update leadRecord;
            }
        } catch (Exception ex) {
            throw new AuraHandledException('Error updating records: ' + ex.getMessage());
        }
    }
    @AuraEnabled
    public static String createFGRRecs(Fixed_Guaranteed_Returns__c fgrRecord){
        try {
            List<Fixed_Guaranteed_Returns__c> fgrList = new List<Fixed_Guaranteed_Returns__c>{fgrRecord};
            insert fgrList;
            return fgrList[0].Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static List<UploadDocumentWrapper> fetchMetadataForDocument(){
        list<Mandaotry_Documents_Check__mdt > mandateDocumentLst = [SELECT Id, Document_Type__c ,Required__c,Person_Type__c,Type__c, Type_of_Customer__c  
                                                                        FROM Mandaotry_Documents_Check__mdt 
                                                                        WHERE Type__c =:'FGR'];
        List<UploadDocumentWrapper> documentWrapper = new List<UploadDocumentWrapper>();
        for(Mandaotry_Documents_Check__mdt data :mandateDocumentLst){
            UploadDocumentWrapper uploadWrapper = new UploadDocumentWrapper();
            uploadWrapper.docName = data.Document_Type__c;
            uploadWrapper.isRequired =  data.Required__c;
            uploadWrapper.documentType = data.Document_Type__c;
            documentWrapper.add(uploadWrapper);
        }
        return documentWrapper;  
    }

    //adarsh
    @AuraEnabled
    public static Furniture_Package__c getFurnitureDetails(String fpId){
        try {
            return [SELECT Id, Name, Price__c, VAT__c FROM Furniture_Package__c WHERE Id = :fpId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
 /*   @AuraEnabled(cacheable=true)
    public static Agency__c getAssociatedAgency(Id eoiId) {
        // Query to get the associated agency from EOI record
        EOI__c eoiRecord = [SELECT Id, Agency_Name__c FROM EOI__c WHERE Id = :eoiId LIMIT 1];
        if (eoiRecord != null && eoiRecord.Agency_Name__c != null) {
            System.debug('eoiRecord ' + eoiRecord);
            return [SELECT Id, Name FROM Agency__c WHERE Id = :eoiRecord.Agency_Name__c LIMIT 1];
        }
       
        return null;
    }*/
    
    @AuraEnabled(cacheable=true)
    public static EOI__c getEOIRecordDetails(Id eoiId) {
        return [SELECT Id, Mode_of_Payment__c, Agency_Name__c FROM EOI__c WHERE Id = :eoiId LIMIT 1];
    }
        

    public class UploadDocumentWrapper {
        @AuraEnabled public String docName { get; set; }
        @AuraEnabled public Boolean isRequired { get; set; }
        @AuraEnabled public String contentDocumentId { get; set; }
        @AuraEnabled public String documentType { get; set; }
    }
    public class OtherChargesWrapper{
        @AuraEnabled public String chargesType{get;set;}
        @AuraEnabled public String chargesName{get;set;}
        @AuraEnabled public Decimal chargesAmount{get;set;}
        @AuraEnabled public Decimal chargesPercentageRate{get;set;}
        @AuraEnabled public Decimal chargesVatRate{get;set;}
        @AuraEnabled public Decimal chargesVatPercentage{get;set;}
        @AuraEnabled public Id chargesId{get;set;}
        @AuraEnabled public Decimal immediateRegistrationFees{get;set;} //newly field created on other charge object

        public OtherChargesWrapper() {
            chargesAmount = 0;
        }
    }
    public class PromotionApplicationsWrapper{
        @AuraEnabled public Id promotionId{get;set;}
        @AuraEnabled public String promotion{get;set;}
        @AuraEnabled public String promotionType{get;set;}
        @AuraEnabled public Decimal promotionDiscountAmount{get;set;}
        @AuraEnabled public Decimal promotionDiscountPercentage{get;set;}
        @AuraEnabled public Boolean isAppliedPromotion{get;set;}
        /* @AuraEnabled public Id promotionId{get;set;}
        @AuraEnabled public Id promotionId{get;set;}
        @AuraEnabled public Id promotionId{get;set;}
        @AuraEnabled public Id promotionId{get;set;}
        @AuraEnabled public Id promotionId{get;set;} */
    }
    public class loggedInUsersManagerAndHOSWrapper{
        @AuraEnabled public Id salesManagerId{get;set;}
        @AuraEnabled public Id salesDirectorId{get;set;}
        @AuraEnabled public Id headOfSalesId{get;set;}
        @AuraEnabled public Id salesExecutiveId{get;set;}
        @AuraEnabled public Boolean isSalesManager{get;set;}
        @AuraEnabled public Boolean isSalesDirector{get;set;}
        @AuraEnabled public Boolean isHOS{get;set;}
        @AuraEnabled public Boolean isPCUser{get;set;}
    }
    public class DealsSplitWrapper{
        @AuraEnabled public String actualManagerId{get;set;}
        @AuraEnabled public String selectedManagerId{get;set;}
    }
    public class SalesExecutiveDealsSplit{
        @AuraEnabled public String salesExecutiveId{get;set;}
        @AuraEnabled public String role{get;set;}
    }
    public class InventoryFilterWrapper{
        @AuraEnabled public String property {get;set;}
        @AuraEnabled public String building {get;set;}
        @AuraEnabled public String bedroom {get;set;}
        @AuraEnabled public Double startUnitArea {get;set;}
        @AuraEnabled public Double endUnitArea {get;set;}
        @AuraEnabled public Double startPrice {get;set;}
        @AuraEnabled public Double endPrice {get;set;}
        @AuraEnabled public string unitType {get;set;}
        @AuraEnabled public string classification {get;set;}
        @AuraEnabled public String floor { get; set; }
        @AuraEnabled public String view { get; set; }
        @AuraEnabled public Boolean jv_unit { get; set; }
        @AuraEnabled public string topology { get; set; }
        
    }
    public class fileDataWrapper{
        @AuraEnabled public string filename{get;set;}
        @AuraEnabled public string fileType{get;set;}
        @AuraEnabled public string contentVersionId{get;set;}
        @AuraEnabled public string contentDocumentId{get;set;}
    }
    public class proceedSelectedInventoryDataWrapper{
        @AuraEnabled public inventory__c inventory{get;set;}
        @AuraEnabled public Integer newTokenAmount {get;set;}
        @AuraEnabled public Integer newjvamount {get;set;}
        @AuraEnabled public Id selectedFurniture {get;set;}
        @AuraEnabled public string selectedPaymentPlan{get;set;}
        @AuraEnabled public string paymentMode{get;set;}
        @AuraEnabled public string paymentReference{get;set;}
        @AuraEnabled public List<fileDataWrapper> fileData{get;set;}
        @AuraEnabled public string actualPaymentPlan{get;set;}
        @AuraEnabled public List<scheduledPPLineItems> scheduledPPLineItemsData{get;set;}
        @AuraEnabled public Boolean isChangedScheduledPPLineItems{get;set;}
        @AuraEnabled public Boolean isDiscountApplied{get;set;}
        @AuraEnabled public Decimal discountedPercentage{get;set;}
        @AuraEnabled public Decimal otherCharges{get;set;}
        @AuraEnabled public Decimal discountAmount{get;set;}
        @AuraEnabled public Decimal sellingPrice{get;set;}
        @AuraEnabled public Decimal netAmount{get;set;}
        @AuraEnabled public Boolean isAppliedDLD{get;set;}
        @AuraEnabled public Decimal eoiAmount{get;set;}
        @AuraEnabled public Decimal popAmount{get;set;}
        @AuraEnabled public Decimal tradeinAmount{get;set;}
        @AuraEnabled public Decimal regisFees{get;set;}
        @AuraEnabled public Decimal regisFeesPercentage{get;set;}
        @AuraEnabled public Decimal originalRegisFees{get;set;}
        @AuraEnabled public Decimal vatAmount{get;set;}
        @AuraEnabled public Decimal vatRate{get;set;}
        @AuraEnabled public String vatUsageType{get;set;}
        @AuraEnabled public Decimal regFeesVatRate{get;set;}
        @AuraEnabled public Decimal regFeesWithVatRate{get;set;}
        @AuraEnabled public String fgrRecordId{get;set;}
        @AuraEnabled public List<OtherChargesWrapper> listOfOtherCharges{get;set;}
        @AuraEnabled public List<PromotionApplicationsWrapper> promotionList{get;set;}
        /* @AuraEnabled public scheduledPPLineItemsWrapper scheduledPPLineItems{get;set;} */
    }
    public class tokenPaymentDetailsWrapper{
        @AuraEnabled public Integer sumOfAllTokenAmount{get;set;}
        @AuraEnabled public string eoiReferenceNumber{get;set;}
        @AuraEnabled public string selectedPaymentMode{get;set;}
        @AuraEnabled public List<fileDataWrapper> fileData{get;set;}
    }
    public class milestoneWrapper{
        @AuraEnabled public String label{get;set;}
        @AuraEnabled public String value{get;set;}
    }
    public class scheduledPPForSelectedPaymentPlanWrapper{
        @AuraEnabled public Integer index{get;set;}
        @AuraEnabled public Date SPDate{get;set;}
        @AuraEnabled public string SPName{get;set;}
        @AuraEnabled public Decimal SPPercent{get;set;}
        @AuraEnabled public Id SPPayment_Milestone{get;set;}
        @AuraEnabled public Decimal milestoneDays{get;set;}
        @AuraEnabled public Boolean isDisabled{get;set;}
        @AuraEnabled public string DueType{get;set;}
        @AuraEnabled public Boolean isDateDueType{get;set;}
        @AuraEnabled public Boolean isOtherDueType{get;set;}
        @AuraEnabled public string MilestoneArabicName{get;set;}
        @AuraEnabled public List<milestoneWrapper> listOfMileStones{get;set;}
        @AuraEnabled public List<milestoneWrapper> listOfDueTypes{get;set;}
        @AuraEnabled public Boolean isImmediateMilestone{get;set;}
        @AuraEnabled public Boolean isMonthlyInstallmentPlan{get;set;}
        @AuraEnabled public Boolean isInvoiceGenerated{get;set;}
    }
    public class scheduledPPLineItems{
        @AuraEnabled public Date SPDate{get;set;}
        @AuraEnabled public Id SPPayment_Milestone{get;set;}
        @AuraEnabled public Decimal SPPercent{get;set;}
        @AuraEnabled public Decimal milestoneDays{get;set;}
        @AuraEnabled public Decimal percentAmount{get;set;}
        @AuraEnabled public Decimal amountAfterDiscount{get;set;}
        @AuraEnabled public String SPName{get;set;}
        @AuraEnabled public string DueType{get;set;}
        @AuraEnabled public string MilestoneArabicName{get;set;}
    }
    public class scheduledPPLineItemsWrapper{
        @AuraEnabled public Boolean isChangedScheduledPPLineItems{get;set;}
        @AuraEnabled public List<scheduledPPLineItems> passedArray{get;set;}
    }
    public class selectedInventoriesParentWrapper{
        @AuraEnabled public List<Payment_Plan__c> selectedBuildingPaymentPlanList{get;set;}
        @AuraEnabled public List<selectedInventoriesWrapper> selectedInventoriesWrapper{get;set;}
        @AuraEnabled public List<Map<String, String>> furniturePackageOptions {get;set;}
        @AuraEnabled public Map<Id, Furniture_Package__c> furnitureMap {get;set;}
    }
    public class selectedInventoriesWrapper{
        @AuraEnabled public Inventory__c selectedInventory{get;set;}
        @AuraEnabled public Customer_Unit__c selectedUnit{get;set;}
        @AuraEnabled public Boolean isApplicableForDiscount{get;set;}
        @AuraEnabled public Boolean isApplyBtnDisabled{get;set;}
        @AuraEnabled public Boolean isShowInventoryLevelPaymentPlan{get;set;}
        @AuraEnabled public Decimal appliedDiscount{get;set;}
        @AuraEnabled public Decimal discountAmount{get;set;}
        @AuraEnabled public Decimal sellingPrice{get;set;}
        @AuraEnabled public Decimal minsellingPrice{get;set;}
        @AuraEnabled public Decimal netAmount{get;set;}
        @AuraEnabled public Decimal otherCharges{get;set;}
        @AuraEnabled public Decimal newTokenAmount{get;set;}
        @AuraEnabled public Boolean isAppliedDLD{get;set;}
        @AuraEnabled public Boolean isDiscountApplied{get;set;}
        @AuraEnabled public Boolean isApplicableForPromotion{get;set;}
        @AuraEnabled public Decimal regisFees{get;set;}
        @AuraEnabled public Decimal regisFeesPercentage{get;set;}
        @AuraEnabled public Decimal originalRegisFees{get;set;}
        @AuraEnabled public Decimal vatAmount{get;set;}
        @AuraEnabled public Decimal vatRate{get;set;}
        @AuraEnabled public String vatUsageType{get;set;}
        @AuraEnabled public Decimal regFeesVatRate{get;set;}
        @AuraEnabled public Decimal regFeesWithVatRate{get;set;}
        @AuraEnabled public List<OtherChargesWrapper> listOfOtherCharges{get;set;}
        @AuraEnabled public List<milestoneWrapper> discountType{get;set;}
        @AuraEnabled public String discountTypeDefaultValue{get;set;}
        @AuraEnabled public Decimal discountPercentAndAmountValue{get;set;}
        @AuraEnabled public Decimal defaultTokenAmount { get; set; }
        @AuraEnabled public Id selectedFurniture {get;set;}

        //adarsh
        @AuraEnabled public String selectedFurnitureName {get;set;}
        @AuraEnabled public Decimal selectedFurniturePrice {get;set;}
        @AuraEnabled public Decimal selectedFurnitureVAT {get;set;}
        @AuraEnabled public Boolean isFPSelected {get;set;}
        @AuraEnabled public Boolean isFPDisabled {get;set;}
        @AuraEnabled public Boolean isFPAvailable {get;set;}
        @AuraEnabled public List<Map<String, String>> fpOptions {get;set;}
    }
}