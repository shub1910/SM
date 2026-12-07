public with sharing class InventoryBookingController {

    public static final String INVENTORY_STATUS_AVAILABLE = 'Available';
    public static final String INVENTORY_STATUS_RESERVED = 'Reserved';
    public static final String INVENTORY_STATUS_PRE_RESERVED = 'Pre-reserved';
    public static final String DEAL_STATUS_UNDER_APPROVAL = 'Pending Verification';
    public static final String DEAL_STATUS_PRE_RESERVED = 'Pre-reserved';
    public static final String PAYMENT_STATUS_ACTIVE = 'Active';

    @AuraEnabled
    public static Id getSalesOfferFileLink(Id salesOfferId){
        try {
            List<ContentDocumentLink> cdls = [SELECT ContentDocument.Title, ContentDocumentId,LinkedEntityId 
                        FROM ContentDocumentLink
                        WHERE ContentDocument.Title LIKE '%Sales%' AND LinkedEntityId = :salesOfferId
                        ORDER BY SystemModstamp DESC
            ];
            if(cdls != null && !cdls.isEmpty()) return cdls[0].ContentDocumentId;
            return null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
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
        // Map<Id, Building__c> buldingMap = new Map<Id, Building__c> ([SELECT Id FROM Building__c WHERE Project__r.Active_Property__c = TRUE]);
        List<Building__c> buildingList = [SELECT Id, Project__c, (SELECT Id FROM Inventories__r WHERE (Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR (Generic_Inventory__c = TRUE)) FROM Building__c WHERE Project__r.Active_Property__c = TRUE];
        Set<String> projectIdSet = new Set<String> ();
        if(!buildingList.isEmpty()) {
            for (Building__c building :buildingList) {
                if(!building.Inventories__r.isEmpty()) {
                    projectIdSet.add(building.Project__c);
                }
            }
        }

        if(!projectIdSet.isEmpty()) {
            return [SELECT Id, Name FROM Project__c WHERE Id IN:projectIdSet];
        } else {
            return null;
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static String getSalesAdmin() {
        system.debug('test');
        User user = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()];
        if(user.Profile.Name == 'Sales Admin')
            return user.Profile.Name;
        else return null;
    }

    @AuraEnabled
    public static List<Building__c> getBuildingRecords(String projectId){
        try {
            List<Building__c> buildingList = new List<Building__c>();
            for(Building__c building : [SELECT Id,Name,Project__c,Building_Code__c, (SELECT Id FROM Inventories__r WHERE (Inventory_Status__c = 'Available' AND Is_Under_Approval__c = FALSE) OR (Generic_Inventory__c = TRUE)) FROM Building__c WHERE Project__c =: projectId]){
                if((!building.Inventories__r.isEmpty())) {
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
                                        AND project__c =: projectId AND Status__c =:InventoryBookingController.PAYMENT_STATUS_ACTIVE]){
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
                                       FROM Inventory__c WHERE Inventory_Status__c =:InventoryBookingController.INVENTORY_STATUS_AVAILABLE AND Unit_Code__c LIKE : unitCodeNew];
            return (inventory.size() > 0) ? inventory : null;
        }catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        
                 //
    }
    @AuraEnabled
    public static List<Inventory__c> getFilteredUnits(InventoryFilterWrapper filterWrapper,string invStatus){
        user loggedInProfile = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()];
        List<Inventory__c> inventoryList = new List<Inventory__c>();
        system.debug('filterWrapper building ==> '+ filterWrapper);
        String invetoryStatus = InventoryBookingController.INVENTORY_STATUS_AVAILABLE;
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
        String query = 'SELECT Id,Name,Saleable_Area_sq_ft__c,Classification__c,Parking_slot__c,Project__r.Name,Project__r.Project_Currency__c ,Min_Selling_Price__c,Unit_Price_Number__c,No_of_Bedrooms__c,Unit_Type__c,Project_Country__c,Token_Amount_Number__c,Building__c,Unit_Code__c,Unit_Name__c,Inventory_Status__c, Floor__c, Floor__r.name, User__r.Name, User__c, Generic_Inventory__c';
        query += ' FROM Inventory__c WHERE Inventory_Status__c =: invetoryStatus AND';
        query += ' (Generic_Inventory__c = TRUE OR (Project__c =:propertyId AND Is_Under_Approval__c = FALSE ';
        if(buildingId != '' && buildingId != 'none' && buildingId != null){
            query += ' AND Building__c =: buildingId';
        }
        //Added by Sujata
        if (classification != 'None' && classification != '' && classification != null) {
            System.debug('Applying classification filter: ' + classification);
            query += ' AND Classification__c =: classification'; 
        }
        if(bedroom != 'All'){
            query += ' AND No_of_Bedrooms__c  =: bedroom ';
        }
        if(startUnitArea != 0){
            query += ' AND Saleable_Area_sq_ft__c  >=: startUnitArea ';
        }
        if(endUnitArea != 0){
            query += ' AND Saleable_Area_sq_ft__c  <=: endUnitArea ';
        }
        if(startPrice != 0){
            query += ' AND Min_Selling_Price__c  >=: startPrice ';
        }
        if(endPrice != 0){
            query += ' AND Unit_Price_Number__c  <=: endPrice ';
        }
        if(unitType != 'None' && unitType != '' && unitType != null){
            query += ' AND Unit_Type__c  =: unitType ';
        }
        if(String.isNotEmpty(floor) && unitType != 'none') {
            query += ' AND floor__c =:floor';
        }
        if(String.isNotEmpty(unitType) && unitType != 'none') {
            query += ' AND Unit_Type__c =:unitType';
        }

        if(String.isNotEmpty(view) && view != 'none') {
            query += ' AND Unit_View__c =:view';
        } 

        if(jv_unit != null) {
            query += ' AND is_JV__c =:jv_unit';
            // query += ' AND Building__r.Project__r.Flag_for_JV_Units__c =:jv_unit';
        }
       
        // if(loggedInProfile.profile.Name == 'Sales Admin'){
        //      query += ' AND Inventory_Status__c =:invStatus';
        // }else{
        //     query += ' AND Inventory_Status__c =: invetoryStatus';
        // }
        query += '))'; 
        System.debug('=== query=== '+query);
        for(Inventory__c inv : Database.query(query)){
            inventoryList.add(inv);
        }
        return inventoryList;
    }
    @AuraEnabled
    public static selectedInventoriesParentWrapper getSelectedInventoriesData(List<String> selectedInventoriesId, String selectedBuildingId){
        try {
            selectedInventoriesParentWrapper parentWrapper = new selectedInventoriesParentWrapper();
            List<Payment_Plan__c> defaultPlans = new List<Payment_Plan__c>();
            List<Payment_Plan__c> nonDefaultPlans = new List<Payment_Plan__c>();
            List<Payment_Plan__c> ppList = [SELECT Id,Name,Building__c,createdDate,Default_Plan__c from Payment_Plan__c where Building__c =: selectedBuildingId AND Active__c = true ORDER BY createdDate DESC];
            String projectId = [SELECT Id,project__c from Building__c where id =: selectedBuildingId].project__c;
            for (Payment_Plan__c pp : ppList) {
                if (pp.Default_Plan__c) {
                    defaultPlans.add(pp);
                } else {
                    nonDefaultPlans.add(pp);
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
            for( Project__c project: [SELECT Id, (SELECT Id, Price_Number__c, Rate__c, Calculation_Type__c,Charges_Name__c,Default_Flag__c from Other_Charges__r where Default_Flag__c = true) FROM Project__c]){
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
            for(Inventory__c selectedInventory : [SELECT Id,Name,Project__c,Saleable_Area_sq_ft__c,Project__r.Name,Project__r.Anticipated_Completion_Date__c,Project__r.Country__c,Project__r.Project_City__c, Min_Selling_Price__c, Unit_Price_Number__c,No_of_Bedrooms__c,Unit_Type__c,Project_Country__c,Token_Amount_Number__c,Building__c,Unit_Code__c,Unit_Name__c,Applicable_Discoount__c,Topology__c,Usage_Type__c,Inventory_Status__c,Classification__c, Floor__c FROM inventory__c WHERE Id IN : selectedInventoriesId]){
                selectedInventoriesWrapper inventoryWrapper = new selectedInventoriesWrapper();
                List<Other_Charges__c> otherChargesList= projectToOtherChargesMap.get(selectedInventory.Project__c);
                Decimal totalPrice=0;
                String regisType;
                Decimal regisFees = 0;
                Decimal regisPercentage = 0;
                List<OtherChargesWrapper> otherChargesWrapperList = new List<OtherChargesWrapper>();
                if(otherChargesList != null && otherChargesList.size() > 0){
                    for(Other_Charges__c oc: otherChargesList){
                        
                        
                        if( oc.Calculation_Type__c == '% of Basic' && selectedInventory.Unit_Price_Number__c!= NULL){
                          if(oc.Charges_Name__c == 'Registration Fees'){
                            regisFees = oc.Rate__c != null ? (oc.Rate__c / 100) * selectedInventory.Unit_Price_Number__c : 0 ;
                            regisPercentage = oc.Rate__c != null ? oc.Rate__c : 0;
                          }else{
                            
                            OtherChargesWrapper chargesWrapper = new OtherChargesWrapper();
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
                            
                            
                            if(oc.Charges_Name__c == 'Registration Fees'){
                                regisFees = (oc.Price_Number__c != null) ? oc.Price_Number__c : 0;
                            }else{
                                OtherChargesWrapper chargesWrapper = new OtherChargesWrapper();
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
                inventoryWrapper.discountTypeDefaultValue = 'Percentage';
                inventoryWrapper.discountPercentAndAmountValue = 0;
                inventoryWrapper.defaultTokenAmount = selectedInventory.Token_Amount_Number__c > 0 ? selectedInventory.Token_Amount_Number__c : 0.0;
                inventoryWrapperList.add(inventoryWrapper);
            }
            system.debug('inventories Ids ==> ' + inventoryWrapperList);
            parentWrapper.selectedInventoriesWrapper = inventoryWrapperList;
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
            List<Payment_Plan__c> paymentPlanList = [SELECT Building__c,Id,Name FROM Payment_Plan__c where Building__c IN : buildingIds];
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

    @AuraEnabled
    public static string createSalesBookingUpdated(String leadId, List<proceedSelectedInventoryDataWrapper> inventoryList, tokenPaymentDetailsWrapper tokenPaymentDetails, List<CreateBuyersController.BuyerWrapper> listOfBuyers , List<DealsSplitWrapper> dealSplitDetails , List<SalesExecutiveDealsSplit> salesExecutiveDealsSplitData , Decimal availableDepositedAmount, Id eligibleDiscountId, agencyWrapper agencyWrapperParam, Boolean iseoipopcheckoff, String jvname){
        try {
           // System.debug('listOfPromotions=='+listOfPromotions);
            Double totalPrice = 0;
            List<String> inventoryNameList = new List<String>();
            Map<Id,Inventory__c> inventoryMap = new Map<Id,Inventory__c>();
            List<Customer_Unit__c> unitList = new List<Customer_Unit__c>();
            Map<Id,Id> inventoryIdSelectedPaymentPlanId = new Map<Id,Id>();
            Map<Id,Approval__c> inventoryIdToApproval = new Map<Id,Approval__c>();
            Map<Id,List<scheduledPPLineItems>> inventoryIdtoListOfScheduledPPLineItems = new Map<Id,List<scheduledPPLineItems>>();
            Map<Id,Set<Id>> inventoryIdToSetOfPromotionsIdsMap = new Map<Id,Set<Id>>();
            Boolean isSubmitForApproval = false;
            Boolean isDiscountTokenPPChange = false;
            Boolean isManagerChangedAndPOPNotUploaded = false;
            String projectId = '';
            
            for(proceedSelectedInventoryDataWrapper proceedDataWrapper : inventoryList){
                system.debug('scheduledPPLineItemsData ===> ' + JSON.serialize(proceedDataWrapper.scheduledPPLineItemsData));
                // Approval__c approval = new Approval__c();
                // system.debug('before assigning ==> ' + approval);
                Inventory__c inv = proceedDataWrapper.inventory;
                totalPrice += inv.Unit_Price_Number__c;
                projectId = proceedDataWrapper.inventory.Project__c;
                inventoryNameList.add(inv.Unit_Code__c);
                
                inv.Inventory_Status__c = (tokenPaymentDetails.selectedPaymentMode != null && tokenPaymentDetails.selectedPaymentMode.containsIgnoreCase('Cash')) ? InventoryBookingController.INVENTORY_STATUS_RESERVED : (tokenPaymentDetails.fileData != null || tokenPaymentDetails.eoiReferenceNumber != null) ? InventoryBookingController.INVENTORY_STATUS_RESERVED : InventoryBookingController.INVENTORY_STATUS_PRE_RESERVED;//InventoryBookingController.INVENTORY_STATUS_RESERVED;
                inv.Inventory_Status__c = InventoryBookingController.INVENTORY_STATUS_PRE_RESERVED;
                inventoryMap.put(inv.Id,inv);
                
                System.debug('listOfPromotions=='+proceedDataWrapper.promotionList);
                if(proceedDataWrapper.promotionList != null && proceedDataWrapper.promotionList.size() > 0){
                    for(PromotionApplicationsWrapper promotion : proceedDataWrapper.promotionList){
                        if(promotion.isAppliedPromotion){
                            if(inventoryIdToSetOfPromotionsIdsMap.containsKey(inv.Id)){
                                inventoryIdToSetOfPromotionsIdsMap.get(inv.Id).add(promotion.promotionId);
                            }else{
                                inventoryIdToSetOfPromotionsIdsMap.put(inv.Id , new set<Id>{promotion.promotionId});
                            }
                        }
                    }
                }

                
                
            }
            UPDATE inventoryMap.values();
            //preparing MAP for UI payment scheduled line items milestoneIdToMilestoneDays
            Map<Id,Decimal> milestoneIdToMilestoneDays = new Map<Id,Decimal>();
            Map<Id,Decimal> milestoneIdToMilestoneMonths = new Map<Id,Decimal>();
            Map<Id,String> milestoneIdToMilestoneName = new map<Id,String>();
            Map<String,String> milestoneIdToEventType = new Map<String,String>();
            
            for(Payment_Milestones__c payMS : [select id,Days__c,name,Milestone_Event__c,Event_Type__c,Months__c from Payment_Milestones__c]){
                milestoneIdToEventType.put(payMS.Id , payMS.Event_Type__c);
                milestoneIdToMilestoneDays.put(payMS.Id, payMS.Days__c);
                milestoneIdToMilestoneMonths.put(payMS.Id, payMS.Months__c);
                milestoneIdToMilestoneName.put(payMS.Id, payMS.Milestone_Event__c);
            }

            //creating sales booking
            Sales_Booking__c booking = new Sales_Booking__c();
            booking.No_of_Booked_Units__c = inventoryList.size();
            if(String.isNotBlank(jvname))   booking.JV_name__c = jvname;
            booking.List_of_Units__c = String.join(inventoryNameList,',');
            booking.Total_Booking_Amount_Number__c = totalPrice;
            booking.Total_Token_Amount_Paid_Number__c = tokenPaymentDetails.sumOfAllTokenAmount;
            booking.Deal_Submission_Date__c = Date.today();
            booking.Project__c = projectId != '' ? projectId : null;
            booking.EOI__c = (tokenPaymentDetails.eoiReferenceNumber != null && tokenPaymentDetails.eoiReferenceNumber != '') ? tokenPaymentDetails.eoiReferenceNumber : null;
            booking.Mode_of_Payment__c = (tokenPaymentDetails.selectedPaymentMode != null && tokenPaymentDetails.selectedPaymentMode != '' && tokenPaymentDetails.selectedPaymentMode != 'undefined') ? tokenPaymentDetails.selectedPaymentMode : '';
            booking.Deal_Expired_Date_and_Time__c = System.now().addHours(16);
            booking.Lead__c = leadId;
            booking.Sales_Manager__c = dealSplitDetails.size() > 0 ? (dealSplitDetails[0].actualManagerId != '' && dealSplitDetails[0].actualManagerId != null) ? dealSplitDetails[0].actualManagerId : null : null;
            booking.Updated_Manager__c = dealSplitDetails.size() > 0 ? (dealSplitDetails[0].selectedManagerId != '' && dealSplitDetails[0].selectedManagerId != null) ? dealSplitDetails[0].selectedManagerId : null : null;
            booking.Head_of_Sales__c =  (dealSplitDetails[2].actualManagerId != '' && dealSplitDetails[2].actualManagerId != null) ? dealSplitDetails[2].actualManagerId : null;
            booking.Updated_HOS__c = (dealSplitDetails[2].selectedManagerId != '' && dealSplitDetails[2].selectedManagerId != null) ? dealSplitDetails[2].selectedManagerId : null ;
            booking.Sales_Director__c = dealSplitDetails.size() > 2 ?  (dealSplitDetails[1].actualManagerId != '' && dealSplitDetails[1].actualManagerId != null) ? dealSplitDetails[1].actualManagerId : null : null;
            booking.Updated_Sales_Director__c = dealSplitDetails.size() > 2 ? (dealSplitDetails[1].selectedManagerId != '' && dealSplitDetails[1].selectedManagerId != null) ? dealSplitDetails[1].selectedManagerId : null : null;
            booking.Sales_Executive_1__c = salesExecutiveDealsSplitData.size() > 0 ? (salesExecutiveDealsSplitData[0].salesExecutiveId != '' && salesExecutiveDealsSplitData[0].salesExecutiveId != null) ? salesExecutiveDealsSplitData[0].salesExecutiveId : null : null;//[select id from user where id =: UserInfo.getUserId()].Id;
            system.debug('booking.Sales_Executive_1__c ==> ' + booking.Sales_Executive_1__c);
            booking.Sales_Executive_2__c = (salesExecutiveDealsSplitData.size() > 2 && salesExecutiveDealsSplitData[1].salesExecutiveId != '' && salesExecutiveDealsSplitData[1].salesExecutiveId != null) ? salesExecutiveDealsSplitData[1].salesExecutiveId : null;
            booking.Sales_Executive_3__c = (salesExecutiveDealsSplitData.size() > 3 && salesExecutiveDealsSplitData[2].salesExecutiveId != '' && salesExecutiveDealsSplitData[2].salesExecutiveId != null) ? salesExecutiveDealsSplitData[2].salesExecutiveId : null;
            booking.Assigned_Approver_1__c = dealSplitDetails.size() > 3 ? (dealSplitDetails[2].selectedManagerId != '' && dealSplitDetails[2].selectedManagerId != null) ? dealSplitDetails[2].selectedManagerId : null : null;
            booking.Agency__c = agencyWrapperParam.agencyId;
            booking.Unregistered_Agency_Name__c = agencyWrapperParam.unregistredAgency;
           // booking.Token_deposit_due_date__c = System.now().addMinutes(30);


            // Moving SB Check boxes here 
            
            booking.No_POP_EOI__c = iseoipopcheckoff;

            if((dealSplitDetails[0].actualManagerId != '' && dealSplitDetails[0].selectedManagerId != '') && (dealSplitDetails[0].actualManagerId != dealSplitDetails[0].selectedManagerId)){
                
                booking.Change_in_Sales_Manager__c = true;
            }   
            for(proceedSelectedInventoryDataWrapper proceedDataWrapper : inventoryList){
            
                inventoryIdSelectedPaymentPlanId.put(proceedDataWrapper.inventory.id,proceedDataWrapper.selectedPaymentPlan);
                inventoryIdtoListOfScheduledPPLineItems.put(proceedDataWrapper.inventory.id,proceedDataWrapper.scheduledPPLineItemsData);
                system.debug('proceedDataWrapper.passedArray ==> ' + proceedDataWrapper.scheduledPPLineItemsData);
               
               

                

                if(proceedDataWrapper.isDiscountApplied){
                    //booking.Reduction_in_price__c = true;
                }
                System.debug('proceedDataWrapper.isChangedScheduledPPLineItems: '+proceedDataWrapper.isChangedScheduledPPLineItems);
                if((proceedDataWrapper.isChangedScheduledPPLineItems != null) && proceedDataWrapper.isChangedScheduledPPLineItems){
                    //approval.Actual_Payment_Plan__c = proceedDataWrapper.actualPaymentPlan;
                    booking.Payment_plan_Change__c = true;
                
                }
                Inventory__c inv = proceedDataWrapper.inventory;
                System.debug('proceedDataWrapper.newTokenAmount: '+proceedDataWrapper.newTokenAmount);
                System.debug('inv.Token_Amount_Number__c: '+inv.Token_Amount_Number__c);

                if(proceedDataWrapper.newTokenAmount < inv.Token_Amount_Number__c){
                    //token amount changed logic here
                    booking.Token_Change__c = true; 
                    
                }
            
            } 
           
            INSERT booking;
            
            //updating lead with record type
            RecordType busineRTId = new RecordType();
            RecordType personRTId = new RecordType();
            List<RecordType> recordTypeList = [select Id,Name,DeveloperName from RecordType where sObjectType='Lead'];
            for(RecordType rt : recordTypeList){
                if(rt.DeveloperName == 'Business_Lead'){
                    busineRTId = rt;
                }else if(rt.DeveloperName == 'Person_Lead'){
                    personRTId = rt;
                }
            }
            if(String.isNotBlank(leadId)){

                Lead leadObj2 = [SELECT Id,FirstName,recordtype.id,recordtype.Name,LastName,Phone,Email,Company FROM Lead WHERE Id =:leadId];
                Lead leadToUpdate = new Lead();
                leadToUpdate.id = leadObj2.id;
                if(leadObj2.Company != ''){
                    leadToUpdate.recordtype = busineRTId;
                }else{
                    leadToUpdate.recordtype = personRTId;
                }
                UPDATE leadToUpdate;
            }

            //creating customer units for the selected inventories
            // Creating Units related to Service Request
            Decimal updatedAvailableEOIDepositedAmount = 0;
            Map<String,List<OtherChargesWrapper>> inventoryIdToListOfOtherChargesMap = new Map<String,List<OtherChargesWrapper>>();
            Map<Id, List<Other_Charges__c>> projectToOtherChargesMap =new Map<Id, List<Other_Charges__c>>();
            for( Project__c project: [SELECT Id, (SELECT Id, Price_Number__c, Rate__c, Calculation_Type__c from Other_Charges__r ) FROM Project__c]){
                projectToOtherChargesMap.put(project.Id, project.Other_Charges__r);
            }

            Date projectHandoverDate = (projectId != null && projectId != '') ? [SELECT id,Anticipated_Handover_Date__c from project__c where id =: projectId].Anticipated_Handover_Date__c : null;
            if(inventoryList.size() > 0){
                for(proceedSelectedInventoryDataWrapper proceedDataWrapper : inventoryList){
                    Decimal totalOtherCharges=0;
                    Customer_Unit__c unit = new Customer_Unit__c();
                    unit.Sales_Booking__c = booking.Id != null ? booking.Id : null;
                    unit.Inventory__c = proceedDataWrapper.inventory.id;
                    if(proceedDataWrapper.listOfOtherCharges != null && proceedDataWrapper.listOfOtherCharges.size() > 0){
                        inventoryIdToListOfOtherChargesMap.put(unit.Inventory__c,proceedDataWrapper.listOfOtherCharges);
                    }
                    unit.Name = proceedDataWrapper.inventory.Unit_Name__c;
                    unit.Project__c = proceedDataWrapper.inventory.Project__c;
                    unit.Token_Amount_Number__c = proceedDataWrapper.newTokenAmount;
                   // unit.Token_Amount_Paid_Date__c = Date.today();
                    unit.No_of_Bedrooms__c = proceedDataWrapper.inventory.No_of_Bedrooms__c != null ? Integer.valueOf(proceedDataWrapper.inventory.No_of_Bedrooms__c) : null; //null check added by karishma
                    unit.Unit_Price_Number__c = proceedDataWrapper.inventory.Unit_Price_Number__c;
                    unit.Building__c  = proceedDataWrapper.inventory.Building__c;
                    unit.Discount__c = (proceedDataWrapper.inventory.Applicable_Discoount__c != null &&  Integer.valueOf(proceedDataWrapper.inventory.Applicable_Discoount__c) != 0) ? proceedDataWrapper.inventory.Applicable_Discoount__c : 0;
                    unit.Discount_Amount_Number__c = (proceedDataWrapper.discountAmount != null &&  Integer.valueOf(proceedDataWrapper.discountAmount) != 0) ? proceedDataWrapper.discountAmount : 0;//(proceedDataWrapper.inventory.Unit_Price_Number__c * proceedDataWrapper.discountedPercentage)/100 : 0;
                    //unit.Status__c = (tokenPaymentDetails.fileData != null || tokenPaymentDetails.eoiReferenceNumber != null) ? 'Reserved' : 'Pre-Reserved';
                    unit.Other_Charges_Number__c = (proceedDataWrapper.otherCharges != null) ? proceedDataWrapper.otherCharges : 0;
                    unit.Selling_Price_Number__c = (proceedDataWrapper.sellingPrice != null) ? proceedDataWrapper.sellingPrice : 0;//(proceedDataWrapper.discountedPercentage != null &&  Integer.valueOf(proceedDataWrapper.discountedPercentage) != 0) ? proceedDataWrapper.inventory.Unit_Price_Number__c - unit.Discount_Amount__c : proceedDataWrapper.inventory.Unit_Price_Number__c;//proceedDataWrapper.inventory.Unit_Price_Number__c - (proceedDataWrapper.inventory.Unit_Price_Number__c * proceedDataWrapper.discountedPercentage)/100 
                    if(String.isNotBlank(jvname))   unit.Selling_Price_Number__c = ( proceedDataWrapper.newjvamount != null) ?  proceedDataWrapper.newjvamount : 0;
                    unit.Registration_Fees_Number__c = (proceedDataWrapper.regisFees != null) ? proceedDataWrapper.regisFees : 0;
                    unit.Registration_Percent__c = (proceedDataWrapper.regisFeesPercentage != null) ? proceedDataWrapper.regisFeesPercentage : 0;
                    unit.VAT_Amount__c = (proceedDataWrapper.vatAmount != null) ? proceedDataWrapper.vatAmount : 0;
                    unit.VAT_Rate__c = (proceedDataWrapper.vatRate != null) ? proceedDataWrapper.vatRate : 0;
                    unit.VAT_Usages_Type__c = (proceedDataWrapper.inventory.Usage_Type__c != null) ? proceedDataWrapper.inventory.Usage_Type__c : null;//(proceedDataWrapper.vatUsageType != null && proceedDataWrapper.vatUsageType != '') ? proceedDataWrapper.vatUsageType : null;
                    unit.Apartment_Type__c = (proceedDataWrapper.inventory.Topology__c != null) ? proceedDataWrapper.inventory.Topology__c : null;// Chnages made by Arundhati on 30-sep-2024 Apartment type field name is changed to Topology and made it as picklist field and changed refrence in code as well
                    // unit.Parking_slot__c = (proceedDataWrapper.inventory.Parking_slot__c != null) ? String.valueOf(proceedDataWrapper.inventory.Parking_slot__c) : null;
                    unit.Registration_Fees_with_VAT__c = (unit.Registration_Fees_Number__c != null && proceedDataWrapper.regFeesVatRate != null) ?  unit.Registration_Fees_Number__c + ((unit.Registration_Fees_Number__c * proceedDataWrapper.regFeesVatRate)/100) : 0 ;
                    // unit.Handover_Date__c = (projectHandoverDate != null) ? projectHandoverDate : null;
                    unit.SPA_Anticipated_Completion_Date__c = proceedDataWrapper.inventory.Project__c != null ? proceedDataWrapper.inventory.Project__r.Anticipated_Completion_Date__c : null;
                    if(unit.Registration_Fees_Number__c != 0){
                        OtherChargesWrapper ocWrapper = new OtherChargesWrapper();
                        ocWrapper.chargesName = 'Registration Fees';
                        ocWrapper.chargesId = null;
                        ocWrapper.chargesAmount = (unit.Registration_Fees_with_VAT__c != 0) ? unit.Registration_Fees_with_VAT__c : unit.Registration_Fees_Number__c;
                        ocWrapper.chargesType = (unit.Registration_Percent__c != 0) ? 'Percentage' : 'Amount';
                        ocWrapper.chargesPercentageRate = unit.Registration_Percent__c;
                        ocWrapper.chargesVatRate = (proceedDataWrapper.regFeesVatRate != null && proceedDataWrapper.regFeesVatRate != 0) ? proceedDataWrapper.regFeesVatRate : 0;
                        if(inventoryIdToListOfOtherChargesMap.containsKey(unit.Inventory__c)){
                            inventoryIdToListOfOtherChargesMap.get(unit.Inventory__c).add(ocWrapper);
                        } else {
                            inventoryIdToListOfOtherChargesMap.put(unit.Inventory__c, new List<OtherChargesWrapper>{ocWrapper});
                        }                        
                    }
                    unit.Net_Amount_Number__c =(proceedDataWrapper.netAmount != null) ? proceedDataWrapper.netAmount : 0;
                    unit.EOI_Token_Amount__c = (proceedDataWrapper.eoiAmount != null) ? proceedDataWrapper.eoiAmount : 0;
                    unit.POP_Token_Amount__c = (proceedDataWrapper.popAmount != null) ? proceedDataWrapper.popAmount : 0;
                    unit.Trade_in_Token_Amount__c = (proceedDataWrapper.tradeinAmount != null) ? proceedDataWrapper.tradeinAmount : 0;
                    if(String.isNotBlank(jvname))   unit.JV_Selling_Price_Difference__c = ((proceedDataWrapper.sellingPrice != null) ? proceedDataWrapper.sellingPrice : 0) - proceedDataWrapper.newjvamount;
                    updatedAvailableEOIDepositedAmount = (unit.EOI_Token_Amount__c != null) ? updatedAvailableEOIDepositedAmount + unit.EOI_Token_Amount__c : updatedAvailableEOIDepositedAmount;
                    unitList.add(unit);
                }
                INSERT unitList;

                /*
                List<Receipt__c> reciptsToInsert = new List<Receipt__c>();
                for (Customer_Unit__c cuitr : unitList) {
                    if(cuitr.EOI_Token_Amount__c != null && cuitr.EOI_Token_Amount__c > 0){
                        reciptsToInsert.add(generateReceiptRecords());
                    }
                    if(cuitr.POP_Token_Amount__c != null && cuitr.POP_Token_Amount__c > 0){
                        reciptsToInsert.add(generateReceiptRecords());
                    }
                    if(cuitr.Trade_in_Token_Amount__c != null && cuitr.Trade_in_Token_Amount__c > 0){
                        reciptsToInsert.add(generateReceiptRecords());
                    }
                }
                */
            }

            if(tokenPaymentDetails.eoiReferenceNumber != null && tokenPaymentDetails.eoiReferenceNumber != ''){
                availableDepositedAmount = (updatedAvailableEOIDepositedAmount != null) ? availableDepositedAmount - updatedAvailableEOIDepositedAmount : availableDepositedAmount;
                EOI__c eoi = new EOI__c(ID = tokenPaymentDetails.eoiReferenceNumber);
                eoi.Deposit_Amount__c = availableDepositedAmount;
                eoi.Status__c = 'Allocated';
                UPDATE eoi;
                list<EOI__c> eoiRecord = [SELECT Id,First_Name__c,Last_Name__c,Company_Name__c,Country_Code__c,Mobile__c,First_Applicant_Address__c,
                                          City__c,Country__c,Email_Address__c,Passport__c,Passport_Expiry_Date__c, Buyer_Type__c 
                                          FROM EOI__c
                                          WHERE Id = :tokenPaymentDetails.eoiReferenceNumber];
                if(!eoiRecord.isEmpty())
                    EOIController.insertAccountAfterEOIInsertion(eoiRecord[0]);//added by harshal
            }
            List<Customer_Unit__c> unitToBeUpdateList = new List<Customer_Unit__c>();
            for(Customer_Unit__c unitToBeUpdate : [SELECT id,Customer_Unit_Code__c,Customer_Code__c,Sales_Booking__c from Customer_Unit__c where Sales_Booking__c =: booking.Id ]){
                unitToBeUpdate.Customer_Code__c = unitToBeUpdate.Customer_Unit_Code__c;
                
                if(booking.Reduction_in_price__c ||  booking.Token_Change__c || booking.Payment_plan_Change__c ||  booking.Change_in_Sales_Manager__c ){
                    unitToBeUpdate.Status__c = 'Booking Under Approval';}
                else{
                    unitToBeUpdate.Status__c = 'Under Verification';
                }
                unitToBeUpdateList.add(unitToBeUpdate);
            }
            if(unitToBeUpdateList.size() > 0){
                UPDATE unitToBeUpdateList;
            }
            //preparing unit id to unit price map
            Map<Id,Decimal> unitIdToUnitPrice = new Map<Id,Decimal>();
            //creating documents for the lead start here
            List<Document__c> documentList = new List<Document__c>();
            List<Promotion_Offered__c> promotionOfferedList = new List<Promotion_Offered__c>();
            List<Customer_Unit_Other_Charges__c> customerUnitOCList = new List<Customer_Unit_Other_Charges__c>();
            if(unitList.size() > 0){
                for(Customer_Unit__c cu :unitList){
                    /* creating othercharges list of selected customer unit start here */
                    if(inventoryIdToListOfOtherChargesMap.containsKey(cu.Inventory__c)){
                        customerUnitOCList.addAll(prepareUnitLevelOtherCharges(cu,inventoryIdToListOfOtherChargesMap.get(cu.Inventory__c)));
                    }
                    /* creating othercharges list of selected customer unit ends here */
                    unitIdToUnitPrice.put(cu.id,cu.Unit_Price_Number__c);

                    if(inventoryIdToSetOfPromotionsIdsMap.containsKey(cu.Inventory__c)){
                        for(Id promId : inventoryIdToSetOfPromotionsIdsMap.get(cu.Inventory__c)){
                            Promotion_Offered__c proOffered = new Promotion_Offered__c();
                            proOffered.Promotion__c = promId;
                            proOffered.Customer_Unit__c = cu.Id;
                            proOffered.Sales_Booking__c = booking.Id;
                            promotionOfferedList.add(proOffered);
                        }
                    }
                    System.debug('promotionOfferedList=='+promotionOfferedList);
                    Document__c doc1 = new Document__c();
                    doc1.Sales_Booking__c = booking.Id;
                    doc1.Lead__c = leadId;
                    doc1.Customer_Unit__c = cu.id;
                    doc1.Document_Type__c = 'Signed SPA';
                    documentList.add(doc1);

                    Document__c doc2 = new Document__c();
                    doc2.Sales_Booking__c = booking.Id;
                    doc2.Lead__c = leadId;
                    doc2.Customer_Unit__c = cu.id;
                    doc2.Document_Type__c = 'Signed URRF';
                    documentList.add(doc2);
                }
            }
            
            if(promotionOfferedList.size() > 0){
                INSERT promotionOfferedList;
            }
            if(customerUnitOCList.size() > 0){
                INSERT customerUnitOCList;
            }
            //creating selected payment plan for each units
            Map<Id,List<scheduledPPLineItems>> unitIdToScheduledPPLineItems = new Map<Id,List<scheduledPPLineItems>>();
            List<Selected_Payment_Plan__c> selectedPPList = new List<Selected_Payment_Plan__c>();
            if(unitList.size() > 0){
                for(Customer_Unit__c cu : unitList){
                    Selected_Payment_Plan__c sPaymentPlan  = new Selected_Payment_Plan__c();
                    sPaymentPlan.Sales_Booking__c = booking.Id != null ? booking.Id : null;
                    sPaymentPlan.Customer_Unit__c = cu.Id;
                    sPaymentPlan.Payment_Plan__c = inventoryIdSelectedPaymentPlanId.containsKey(cu.Inventory__c) ? inventoryIdSelectedPaymentPlanId.get(cu.Inventory__c) : '';
                    sPaymentPlan.Is_Active__c = true;
                    sPaymentPlan.Version__c = 1;
                    unitIdToScheduledPPLineItems.put(cu.Id,inventoryIdtoListOfScheduledPPLineItems.get(cu.Inventory__c));
                    selectedPPList.add(sPaymentPlan);
                }
                INSERT selectedPPList;
            }
            //preparing selected payment plan to scheduled payment plan line items
            Map<Id,List<scheduledPPLineItems>> selectedPaymentIdToScheduledPPLineItems = new Map<Id,List<scheduledPPLineItems>>();
            Map<Id,Selected_Payment_Plan__c> idToSelectedPPs = new Map<Id,Selected_Payment_Plan__c>();
            /* adding here a map to used does the building payment plan for this selected payment plan is monthly installment or not (Added by rahul salunke) */
            Map<Id,Boolean> selectedPPToIsMonthlyInstallmentPlan = new Map<Id,Boolean>();
            for(Selected_Payment_Plan__c selectedPPListForApproval : [SELECT Id,name,Customer_Unit__c,Customer_Unit__r.Inventory__r.Id,Customer_Unit__r.Id,Payment_Plan__r.Building__r.Project__r.Anticipated_Completion_Date__c,Payment_Plan__r.Building__r.Project__r.Anticipated_Handover_Date__c,Payment_Plan__r.Monthly_Installments_Plan__c from Selected_Payment_Plan__c where id IN : selectedPPList]){
                idToSelectedPPs.put(selectedPPListForApproval.Id , selectedPPListForApproval);
                selectedPPToIsMonthlyInstallmentPlan.put(selectedPPListForApproval.Id , selectedPPListForApproval.Payment_Plan__r.Monthly_Installments_Plan__c);
            }
            
            for(Selected_Payment_Plan__c spp : selectedPPList){
                system.debug('spp object ==> ' + JSON.serialize(spp));
                system.debug('spp object id ==> ' + spp.Id);
                selectedPaymentIdToScheduledPPLineItems.put(spp.Id , unitIdToScheduledPPLineItems.get(spp.Customer_Unit__c));
                /*
                if(inventoryIdToApproval.containsKey(idToSelectedPPs.get(spp.Id).Customer_Unit__r.Inventory__r.Id)){
                    Approval__c approval = inventoryIdToApproval.get(idToSelectedPPs.get(spp.Id).Customer_Unit__r.Inventory__r.Id);
                    approval.Customer_Unit__c = idToSelectedPPs.get(spp.Id).Customer_Unit__c;
                    approval.Sales_Booking__c = booking.Id;
                    approval.Selected_Payment_Plan__c = spp.Id;
                    inventoryIdToApproval.put(idToSelectedPPs.get(spp.Id).Customer_Unit__r.Inventory__r.Id,approval);
                }*/
            }
            system.debug('selectedPaymentIdToScheduledPPLineItems ==> ' + selectedPaymentIdToScheduledPPLineItems);
            Sales_Booking__c createdSalesBooking = [select id,Deal_Status__c,Reduction_in_price__c,Token_Change__c,Payment_plan_Change__c,Change_in_Sales_Manager__c,No_POP_EOI__c,
            name,createdDate,Sales_Booking_Number__c from Sales_Booking__c where id =: booking.Id];

            /* updating booking, booking name and sales booking number should be same  */
            createdSalesBooking.Sales_Booking_Number__c = createdSalesBooking.Name;
            System.debug('createdSalesBooking.Reduction_in_price__c: '+createdSalesBooking.Reduction_in_price__c);
            System.debug('createdSalesBooking.Token_Change__c: '+createdSalesBooking.Token_Change__c);
            System.debug('createdSalesBooking.Payment_plan_Change__c: '+createdSalesBooking.Payment_plan_Change__c);
            System.debug('createdSalesBooking.Change_in_Sales_Manager__c: '+createdSalesBooking.Change_in_Sales_Manager__c);
            System.debug('createdSalesBooking.No_POP_EOI__cNo_POP_EOI__c: '+createdSalesBooking.No_POP_EOI__c);
            if(  createdSalesBooking.Token_Change__c || createdSalesBooking.Payment_plan_Change__c   
            ||  createdSalesBooking.Change_in_Sales_Manager__c  ){
                createdSalesBooking.Deal_Status__c = 'Booking Under Approval';}
                else if(createdSalesBooking.No_POP_EOI__c){
                    createdSalesBooking.Token_deposit_due_date__c = System.now().addMinutes(30);createdSalesBooking.Deal_Status__c = 'Under Verification';
                }
                else{
                    createdSalesBooking.Deal_Status__c = 'Under Verification';
                }
            UPDATE createdSalesBooking;
            /** 
            if(inventoryIdToApproval.values().size() > 0){
                INSERT inventoryIdToApproval.values();
                Sales_Booking__c sb = new Sales_Booking__c();
                sb.Id = booking.Id;
                //sb.Approval_Status__c = 'Under Approval';
               // sb.Deal_Status__c = 'Booking Under Approval';
               sb.Deal_Status__c = 'Under Verification';
                UPDATE sb;
                //sending for an approval
                Approval.ProcessSubmitRequest salesbookingApprovalProcess = new Approval.ProcessSubmitRequest();
                salesbookingApprovalProcess.setComments('token amount changed');
                salesbookingApprovalProcess.setObjectId(booking.Id);
                salesbookingApprovalProcess.setSubmitterId(UserInfo.getUserId()); 
                salesbookingApprovalProcess.setProcessDefinitionNameOrId('Sales_Booking_Pricing_Change_Approval');
                //Approval.ProcessResult result = Approval.process(salesbookingApprovalProcess);
                
            }else{
                Sales_Booking__c sb = new Sales_Booking__c();
                sb.Id = booking.Id;
                sb.Deal_Status__c = 'Under Verification';
                UPDATE sb;
            }
            */
            List<Payment_Schedule__c> paymentScheduleList = [SELECT Date__c,Id,Installment_Description__c,Milestone_Event_Arabic__c,Milestone_Event__c,Name,Payment_Milestone__c,Payment_Milestone__r.Days__c,Payment_Plan__c,Percent__c FROM Payment_Schedule__c where Payment_Plan__c =: inventoryIdSelectedPaymentPlanId.values()];
            //Map<Id,List<Payment_Schedule__c>> ppIdToListOfPaymentSchedule = new Map<Id,List<Payment_Schedule__c>>();
            Map<Id,List<scheduledPPLineItems>> ppIdToListOfPaymentSchedule = new Map<Id,List<scheduledPPLineItems>>();
            List<Payment_Line_Item__c> paymentLineItemList = new List<Payment_Line_Item__c>();
            for(Payment_Schedule__c payPlanschedule : paymentScheduleList){
                
                    List<scheduledPPLineItems> listOfPPS = ppIdToListOfPaymentSchedule.get(payPlanschedule.Payment_Plan__c);
                    if(listOfPPS == null){
                        listOfPPS = new List<scheduledPPLineItems>();
                        ppIdToListOfPaymentSchedule.put(payPlanschedule.Payment_Plan__c,listOfPPS);
                    }
                    
                    scheduledPPLineItems sppli = new scheduledPPLineItems();
                    sppli.SPDate = payPlanschedule.Date__c;
                    sppli.SPPayment_Milestone = payPlanschedule.Payment_Milestone__c;
                    sppli.SPPercent = payPlanschedule.Percent__c;
                    sppli.milestoneDays = payPlanschedule.Payment_Milestone__r.Days__c;
                    ppIdToListOfPaymentSchedule.get(payPlanschedule.Payment_Plan__c).add(sppli);
                    
            }
            // preparing map for payment milestone id to name for milestone name immadiate
            Map<Id,String> milestoneIdToName = new Map<Id,String>();
            for(Payment_Milestones__c payMS : [SELECT id,Milestone_Event__c,Type__c from Payment_Milestones__c]){
                if(!milestoneIdToName.containsKey(payMS.Id)){
                    milestoneIdToName.put(payMS.Id, payMS.Milestone_Event__c);
                }
            }
            //creating agreegated payment plan line items for the sales booking level payment plan line item modifications
            List<Aggregated_Payment_Line_Item__c> agreementPPLineItemsList = new List<Aggregated_Payment_Line_Item__c>();
            Date todaysDateForAggregated;
            for(scheduledPPLineItems scheduledItems : inventoryList[0].scheduledPPLineItemsData){
                String milestoneName = (milestoneIdToMilestoneName.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToMilestoneName.get(scheduledItems.SPPayment_Milestone) != null) ? milestoneIdToMilestoneName.get(scheduledItems.SPPayment_Milestone) : '';
                Integer numberOfMilestonePaymentDays = (milestoneIdToMilestoneDays.get(scheduledItems.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneDays.get(scheduledItems.SPPayment_Milestone) : 0; //(Integer) paySchedule.milestoneDays
                system.debug('numberOfMilestonePaymentDays ==> ' + numberOfMilestonePaymentDays);
                //DateTime payDate = (numberOfMilestonePaymentDays != null) ? createdSalesBooking.createdDate + numberOfMilestonePaymentDays : null;
                DateTime payDate;// = (numberOfMilestonePaymentDays != null) ? createdSalesBooking.createdDate + numberOfMilestonePaymentDays : null;
                if(milestoneIdToEventType.containsKey(scheduledItems.SPPayment_Milestone)){
                    if((milestoneIdToName.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToName.get(scheduledItems.SPPayment_Milestone).containsIgnoreCase('BOOKING DATE'))){
                        if(milestoneIdToEventType.get(scheduledItems.SPPayment_Milestone).containsIgnoreCase('Months')){
                            Integer numberOfMonths = (milestoneIdToMilestoneMonths.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToMilestoneMonths.get(scheduledItems.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneMonths.get(scheduledItems.SPPayment_Milestone) : 0;
                            payDate = createdSalesBooking.createdDate.addMonths(NumberOfMonths);
                        }else if(milestoneIdToEventType.get(scheduledItems.SPPayment_Milestone).containsIgnoreCase('Days')){
                            Integer numberOfDays = (milestoneIdToMilestoneDays.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToMilestoneDays.get(scheduledItems.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneDays.get(scheduledItems.SPPayment_Milestone) : 0;
                            payDate = createdSalesBooking.createdDate.addDays(numberOfDays);
                        }
                    }
                }
                Aggregated_Payment_Line_Item__c agreementPPLineItem = new Aggregated_Payment_Line_Item__c();
                agreementPPLineItem.Installment__c = scheduledItems.SPName;
                agreementPPLineItem.Percent__c = scheduledItems.SPPercent;
                agreementPPLineItem.Due_Type__c = scheduledItems.DueType;
                //agreementPPLineItem.Payment_Date__c = (scheduledItems.SPDate != null) ? scheduledItems.SPDate : (milestoneIdToName.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToName.get(scheduledItems.SPPayment_Milestone).containsIgnoreCase('Immediate')) ? System.today() : (payDate != null) ? payDate.Date() : null;//(milestoneName != '' && (milestoneName.containsIgnoreCase('Immediate') || milestoneName.containsIgnoreCase('On or Before'))) ? scheduledItems.SPDate : (payDate != null) ? payDate.Date() : null;
                if((milestoneIdToName.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToName.get(scheduledItems.SPPayment_Milestone).containsIgnoreCase('Immediate'))){
                    agreementPPLineItem.Payment_Date__c = (scheduledItems.SPDate != null) ? scheduledItems.SPDate :  System.today();
                    todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                    system.debug('inside immediate => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                }else if((milestoneIdToName.containsKey(scheduledItems.SPPayment_Milestone) && milestoneIdToName.get(scheduledItems.SPPayment_Milestone).containsIgnoreCase('Due On'))){
                    agreementPPLineItem.Payment_Date__c = (scheduledItems.SPDate != null) ? scheduledItems.SPDate : (todaysDateForAggregated != null) ? todaysDateForAggregated.addMonths(1) : null;
                    todaysDateForAggregated = agreementPPLineItem.Payment_Date__c;
                    system.debug('inside due on => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDateForAggregated => '+todaysDateForAggregated);
                }else{
                    agreementPPLineItem.Payment_Date__c = (scheduledItems.SPDate != null) ? scheduledItems.SPDate :  (payDate != null) ?  payDate.Date() : null ;
                    //system.debug('inside else => agreementPPLineItem.Payment_Date__c => '+ agreementPPLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                }
                agreementPPLineItem.Payment_Milestone__c = scheduledItems.SPPayment_Milestone;
                agreementPPLineItem.Sales_Booking__c = booking.Id;
                agreementPPLineItem.Version__c = 1;
                agreementPPLineItem.Is_Active__c = true;
                agreementPPLineItemsList.add(agreementPPLineItem);
            }
            if(agreementPPLineItemsList.size() > 0){
                INSERT agreementPPLineItemsList;
            }
            if(selectedPPList.size()> 0 && paymentScheduleList.size() > 0){
                for(Selected_Payment_Plan__c spp : selectedPPList){
                    List<scheduledPPLineItems> listOfPaySchedule = new List<scheduledPPLineItems>();
                    if(selectedPaymentIdToScheduledPPLineItems.containsKey(spp.Id) && selectedPaymentIdToScheduledPPLineItems.get(spp.Id) != null){
                        listOfPaySchedule = selectedPaymentIdToScheduledPPLineItems.get(spp.Id);
                    }else{
                        listOfPaySchedule = (ppIdToListOfPaymentSchedule.containsKey(spp.Payment_Plan__c) && ppIdToListOfPaymentSchedule.get(spp.Payment_Plan__c).size() > 0) ? ppIdToListOfPaymentSchedule.get(spp.Payment_Plan__c) : new List<scheduledPPLineItems>();
                    }
                    if(listOfPaySchedule.size() > 0){
                        Date todaysDate;
                        for(scheduledPPLineItems paySchedule : listOfPaySchedule){
                            system.debug('paySchedule serialized===> ' + JSON.serialize(paySchedule));
                            Decimal unitprice = unitIdToUnitPrice.get(spp.Customer_Unit__c);
                            String milestoneName = (milestoneIdToMilestoneName.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToMilestoneName.get(paySchedule.SPPayment_Milestone) != null) ? milestoneIdToMilestoneName.get(paySchedule.SPPayment_Milestone) : '';
                            Integer numberOfMilestonePaymentDays = (selectedPaymentIdToScheduledPPLineItems.containsKey(spp.Id) && selectedPaymentIdToScheduledPPLineItems.get(spp.Id) != null) ? (Integer) milestoneIdToMilestoneDays.get(paySchedule.SPPayment_Milestone) : 0; //(Integer) paySchedule.milestoneDays
                            system.debug('numberOfMilestonePaymentDays ==> ' + numberOfMilestonePaymentDays);
                            //getting milestone type and accordingly create payment date
                            DateTime payDate;// = (numberOfMilestonePaymentDays != null) ? createdSalesBooking.createdDate + numberOfMilestonePaymentDays : null;
                            if(milestoneIdToEventType.containsKey(paySchedule.SPPayment_Milestone)){
                                if((milestoneIdToName.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToName.get(paySchedule.SPPayment_Milestone).containsIgnoreCase('BOOKING DATE'))){
                                    if(milestoneIdToEventType.get(paySchedule.SPPayment_Milestone).containsIgnoreCase('Months')){
                                        Integer numberOfMonths = (milestoneIdToMilestoneMonths.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToMilestoneMonths.get(paySchedule.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneMonths.get(paySchedule.SPPayment_Milestone) : 0;
                                        payDate = createdSalesBooking.createdDate.addMonths(NumberOfMonths);
                                    }else if(milestoneIdToEventType.get(paySchedule.SPPayment_Milestone).containsIgnoreCase('Days')){
                                        Integer numberOfDays = (milestoneIdToMilestoneDays.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToMilestoneDays.get(paySchedule.SPPayment_Milestone) != null) ? (Integer) milestoneIdToMilestoneDays.get(paySchedule.SPPayment_Milestone) : 0;
                                        payDate = createdSalesBooking.createdDate.addDays(numberOfDays);
                                    }
                                }
                            }
                            
                            system.debug('(Integer) paySchedule.Payment_Milestone__r.Days__c; ==> ' + numberOfMilestonePaymentDays + ' payDate ==> '+ payDate);
                            Payment_Line_Item__c paymentLineItem = new Payment_Line_Item__c();
                            if(agreementPPLineItemsList.size() > 0){
                                for(Aggregated_Payment_Line_Item__c agglineItems :agreementPPLineItemsList){
                                    if(agglineItems.Installment__c == paySchedule.SPName){
                                        paymentLineItem.Aggregated_Payment_Line_Item__c = agglineItems.Id;
                                        break;
                                    }
                                }
                            }
                            paymentLineItem.Selected_Payment_Plan__c = spp.Id;
                            paymentLineItem.Installment__c = paySchedule.SPName;
                            paymentLineItem.Due_Amount_Number__c = paySchedule.percentAmount;//(unitprice != null && paySchedule.SPPercent != null) ? ((unitprice * paySchedule.SPPercent) / 100) : 0;
                            system.debug('paySchedule.SPDate ===> ' + paySchedule.SPDate);
                            system.debug('selectedPPToIsMonthlyInstallmentPlan.containsKey(spp.Id) => ' + selectedPPToIsMonthlyInstallmentPlan.containsKey(spp.Id) + ' selectedPPToIsMonthlyInstallmentPlan.get(spp.Id) => ' + selectedPPToIsMonthlyInstallmentPlan.get(spp.Id) + ' milestoneIdToName.containsKey(paySchedule.SPPayment_Milestone) => ' + milestoneIdToName.containsKey(paySchedule.SPPayment_Milestone) + ' milestoneIdToName.get(paySchedule.SPPayment_Milestone) => ' + milestoneIdToName.get(paySchedule.SPPayment_Milestone));
                            if((milestoneIdToName.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToName.get(paySchedule.SPPayment_Milestone).containsIgnoreCase('Immediate'))){
                                paymentLineItem.Payment_Date__c = (paySchedule.SPDate != null) ? paySchedule.SPDate :  System.today();
                                todaysDate = paymentLineItem.Payment_Date__c;
                                system.debug('inside immediate => paymentLineItem.Payment_Date__c => '+ paymentLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                            }else if(selectedPPToIsMonthlyInstallmentPlan.containsKey(spp.Id) && selectedPPToIsMonthlyInstallmentPlan.get(spp.Id) && (milestoneIdToName.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToName.get(paySchedule.SPPayment_Milestone).containsIgnoreCase('Due On'))){
                                paymentLineItem.Payment_Date__c = (paySchedule.SPDate != null) ? paySchedule.SPDate :  todaysDate.addMonths(1);
                                todaysDate = paymentLineItem.Payment_Date__c;
                                system.debug('inside due on => paymentLineItem.Payment_Date__c => '+ paymentLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                            }else{
                                paymentLineItem.Payment_Date__c = (paySchedule.SPDate != null) ? paySchedule.SPDate :  (payDate != null) ?  payDate.Date() : null ;
                                system.debug('inside else => paymentLineItem.Payment_Date__c => '+ paymentLineItem.Payment_Date__c + ' todaysDate => '+todaysDate);
                            }
                            // paymentLineItem.Payment_Date__c = (paySchedule.SPDate != null) ? paySchedule.SPDate : (milestoneIdToName.containsKey(paySchedule.SPPayment_Milestone) && milestoneIdToName.get(paySchedule.SPPayment_Milestone).containsIgnoreCase('Immediate')) ? System.today() : (payDate != null) ? payDate.Date() : null;//(milestoneName != '' && (milestoneName.containsIgnoreCase('Immediate') || milestoneName.containsIgnoreCase('On or Before'))) ? paySchedule.SPDate : (payDate != null) ? payDate.Date() : null;
                            paymentLineItem.Milestone__c = paySchedule.SPPayment_Milestone;
                            paymentLineItem.Percent__c = paySchedule.SPPercent;
                            paymentLineItem.Due_Type__c = paySchedule.DueType;
                            paymentLineItemList.add(paymentLineItem);
                        }
                    }
                    
                }
                INSERT paymentLineItemList;
            }
            //creating document if proof of payment is uploaded
            if(tokenPaymentDetails.fileData != null){
                for(fileDataWrapper itr : tokenPaymentDetails.fileData){
                    Document__c doc3 = new Document__c();
                    doc3.Sales_Booking__c = booking.Id;
                    doc3.File_URL__c = '/'+itr.contentVersionId;
                    doc3.Lead__c = leadId;
                    doc3.Document_Type__c = 'Proof of Payment';
                    doc3.Sub_Type__c = 'Token Amount Proof of Payment';
                    doc3.FileExtension__c = itr.fileType;
                    documentList.add(doc3);
                }
            }
            //updating list of buyers with sales booking id
            CreateBuyersController.insertBuyersData(listOfBuyers, string.valueOf(booking.Id));
            if(documentList.size() > 0){
                INSERT documentList;
                if(tokenPaymentDetails.fileData != null && !tokenPaymentDetails.fileData.isEmpty()){
                    Map<String, Document__c> documentInsertMap = new Map<String, Document__c>();
                    Map<String, contentVersion> documentFileInsertMap = new Map<String, contentVersion>();
                    System.debug('booking.Id: '+booking.Id);
                    System.debug('leadId: '+leadId);
                    System.debug('proofOfPaymentDocIds: '+[select id,Name,Document_Type__c,Lead__c,Sales_Booking__c,FileExtension__c from Document__c where Document_Type__c = 'Proof of Payment' AND Sales_Booking__c =: booking.Id AND Lead__c =: leadId]);
                    List<Document__c> proofOfPaymentDocId = [select id,Name,Document_Type__c,Lead__c,Sales_Booking__c,FileExtension__c from Document__c where Document_Type__c = 'Proof of Payment' AND Sales_Booking__c =: booking.Id AND Lead__c =: leadId];
                    for (Document__c itr : proofOfPaymentDocId) {
                        documentInsertMap.put(itr.Name, itr);
                    }

                    List<Id> cvIds = new List<Id>();
                    for(fileDataWrapper itr : tokenPaymentDetails.fileData){
                        if(!cvIds.contains(itr.contentVersionId))    cvIds.add(itr.contentVersionId);
                    }

                    Map<Id, Blob> cvIdToBlob = DocumentListUploadFileController.getContentVersionBlobs(cvIds);

                    if(proofOfPaymentDocId != null){
                        
                        Integer index = 0;
                        Map<String, Map<String, String>> docnametoproofOfPaymentDocMap = new Map<String, Map<String, String>>();
                        List<ContentVersion> toUpdateCV = new List<ContentVersion>();
                        for(fileDataWrapper itr : tokenPaymentDetails.fileData){
                            ContentVersion cv = new ContentVersion();
                            // cv.Id = itr.ContentVersionId;
                            cv.Title = itr.filename;
                            cv.PathOnClient = '/' + itr.filename;
                            cv.VersionData = cvIdToBlob.get(itr.ContentVersionId);//EncodingUtil.base64Decode(tokenPaymentDetails.fileData.base64);
                            cv.IsMajorVersion = true;
                            toUpdateCV.add(new ContentVersion(Id = itr.ContentVersionId, Document_Type__c = proofOfPaymentDocId[index].Document_Type__c));
                            documentFileInsertMap.put(proofOfPaymentDocId[index].Name, cv);
                            docnametoproofOfPaymentDocMap.put(
                                proofOfPaymentDocId[index].Name,
                                new Map<String, String>{
                                    'docType' => 'Proof of Payment',
                                    'Document_Type__c' => 'Proof of Payment',
                                    'fileType' => documentList[index].FileExtension__c,
                                    'FileExtension__c' => documentList[index].FileExtension__c,
                                    'docId' => documentList[index].Id,
                                    'Id' => documentList[index].Id,
                                    'recordId' => booking.Id,
                                    'Sales_Booking__c' => booking.Id
                                }
                            );
                            index += 1;
                        }

                        if(!toUpdateCV.isEmpty())   update toUpdateCV;
                        
                        // DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap,proofOfPaymentDocId[0].Document_Type__c,proofOfPaymentDocId[0].FileExtension__c,proofOfPaymentDocId[0].Id, proofOfPaymentDocId[0].Sales_Booking__c);
                        DocumentListUploadFileController.insertfileData(documentFileInsertMap, documentInsertMap, docnametoproofOfPaymentDocMap, booking.Id);
                    }
                }
                
            }

            List<Applied_Discount__c> appliedDiscount = new List<Applied_Discount__c>();
            for (Customer_Unit__c itr : unitList) {
                appliedDiscount.add(new Applied_Discount__c(
                    Customer_Unit__c = itr.Id,
                    Eligible_Discount__c = eligibleDiscountId
                ));
            }

            insert appliedDiscount;
            return booking.Id;
        } catch (Exception e) {
            system.debug('linke' + e.getLineNumber() + '::message::'+e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
    }

    public static List<Customer_Unit_Other_Charges__c> prepareUnitLevelOtherCharges(Customer_Unit__c unit, List<OtherChargesWrapper> otherChargesList){
        List<Customer_Unit_Other_Charges__c> otherChargeList = new List<Customer_Unit_Other_Charges__c>();
        System.debug('otherChargesList=='+otherChargesList);
        for(OtherChargesWrapper oc : otherChargesList){
            Customer_Unit_Other_Charges__c unitOC = new Customer_Unit_Other_Charges__c();
            unitOC.Charges_Name__c = oc.chargesName;
            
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
    public static List<scheduledPPForSelectedPaymentPlanWrapper> getScheduledPaymentPlans(String paymentPlanId){
        try {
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
            //preparing wrapper here to returning to lwc component
            Integer indexVal = 0;
            for(Payment_Schedule__c schedulePP : schedulePPList){
                scheduledPPForSelectedPaymentPlanWrapper scheduledPPWrapper = new scheduledPPForSelectedPaymentPlanWrapper();
                scheduledPPWrapper.index = indexVal += 1;
                scheduledPPWrapper.SPDate = schedulePP.Date__c;
                scheduledPPWrapper.SPName = schedulePP.Installment__c;
                scheduledPPWrapper.SPPercent = schedulePP.Percent__c;
                scheduledPPWrapper.SPPayment_Milestone = paymentPlanIdToMilestoneName.get(schedulePP.id);
                scheduledPPWrapper.milestoneDays = schedulePP.Payment_Milestone__r.Days__c;
                scheduledPPWrapper.DueType = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? schedulePP.Due_Type__c : 'Date Based';
                scheduledPPWrapper.isDisabled = true;
                scheduledPPWrapper.MilestoneArabicName = paymentPlanIdToMilestoneArabicName.get(schedulePP.id);
                scheduledPPWrapper.listOfMileStones = (schedulePP.Due_Type__c != '' && schedulePP.Due_Type__c != null) ? InventoryBookingController.getCriteriaBasedMilestones(schedulePP.Due_Type__c) : InventoryBookingController.getCriteriaBasedMilestones('Date Based');
                scheduledPPWrapper.listOfDueTypes = listOfDueTypesWrapper;
                scheduledPPWrapper.isImmediateMilestone = true;
                scheduledPPWrapper.isMonthlyInstallmentPlan = (schedulePP.Payment_Plan__r.Monthly_Installments_Plan__c != null) ? schedulePP.Payment_Plan__r.Monthly_Installments_Plan__c : false;
                scheduledPPWrapper.isInvoiceGenerated = false;
                listOfScheduledPPWrapper.add(scheduledPPWrapper);
             }
            system.debug('paymentPlanIdToMilestoneName ==> '+ paymentPlanIdToMilestoneName);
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
            for(Inventory__c inv : [SELECT id,Inventory_Status__c,Unit_Name__c from inventory__c where id IN : selectedInventoriesId]){
                if(!inv.Inventory_Status__c.containsIgnoreCase('Available')){
                    unAvailableInventories.add(inv.Unit_Name__c);
                }
            }
            return (unAvailableInventories.size() > 0) ? unAvailableInventories : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    public class OtherChargesWrapper{
        @AuraEnabled public String chargesType{get;set;}
        @AuraEnabled public String chargesName{get;set;}
        @AuraEnabled public Decimal chargesAmount{get;set;}
        @AuraEnabled public Decimal chargesPercentageRate{get;set;}
        @AuraEnabled public Decimal chargesVatRate{get;set;}
        @AuraEnabled public Id chargesId{get;set;}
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
    }
    public class fileDataWrapper{
        @AuraEnabled public string filename{get;set;}
        @AuraEnabled public string fileType{get;set;}
        @AuraEnabled public string contentVersionId{get;set;}
    }
    public class proceedSelectedInventoryDataWrapper{
        @AuraEnabled public inventory__c inventory{get;set;}
        @AuraEnabled public Integer newTokenAmount {get;set;}
        @AuraEnabled public Integer newjvamount {get;set;}
        @AuraEnabled public string selectedPaymentPlan{get;set;}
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
    }
}