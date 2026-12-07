public with sharing class CommissionDetailController {
    @AuraEnabled(cacheable=true)
    public static List<Commission_Detail__c> getCommissionDetails(String cdName,String brokerName, String status, String unitName, String agencyName, String sbName, String reservationDate) {
        String query = 'SELECT Id, Name, Customer_Unit__c, Customer_Unit__r.Name, Sales_Booking__c, Sales_Booking__r.Name, Status__c, Agency__c,Agency__r.Name, Broker_Name__c, Commission_Amount__c,Is_Broker_Sale__c,Sales_Booking__r.Deal_Submission_Date__c FROM Commission_Detail__c WHERE Id != null';

        if (String.isNotBlank(cdName)) {
            query += ' AND Name LIKE \'%' + cdName + '%\'';
        }
        if (String.isNotBlank(brokerName)) {
            query += ' AND Broker_Name__c LIKE \'%' + brokerName + '%\'';
        }
        if (String.isNotBlank(status)) {
            query += ' AND Status__c = :status';
        }
        if (String.isNotBlank(unitName)) {
            query += ' AND Customer_Unit__r.Name like  \'%' + unitName + '%\'';
        }
        if (String.isNotBlank(agencyName)) {
            // query += ' AND Agency__c = :agencyId';
            query += ' AND Agency__r.Name like  \'%' + agencyName + '%\'';
        }
        if (String.isNotBlank(sbName)) {
            // query += ' AND Sales_Booking__c = :sbId';
            query += ' AND Sales_Booking__r.Name like  \'%' + sbName + '%\'';
        }
        if (String.isNotBlank(reservationDate)) {
            Date parsedDate = Date.valueOf(reservationDate);
            query += ' AND Sales_Booking__r.Deal_Submission_Date__c = :parsedDate';
        }

        query += ' ORDER BY CreatedDate DESC LIMIT 200';
        return Database.query(query);
    }

    @AuraEnabled(cacheable=true)
    public static List<Customer_Unit__c> getCustomerUnits(String searchKey) {
        return [SELECT Id, Name FROM Customer_Unit__c WHERE Name LIKE :('%' + searchKey + '%') LIMIT 20];
    }
    @AuraEnabled(cacheable=true)
    public static List<Agency__c> getAgencies(String searchKey) {
        return [SELECT Id, Name FROM Agency__c WHERE Name LIKE :('%' + searchKey + '%') LIMIT 20];
    }
    @AuraEnabled(cacheable=true)
    public static List<Sales_Booking__c> getSalesBookings(String searchKey) {
        return [SELECT Id, Name FROM Sales_Booking__c WHERE Name LIKE :('%' + searchKey + '%') LIMIT 20];
    }
}