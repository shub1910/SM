public class NetworkAccessValidator {
    @testVisible
    private static final String RESTRICT_LOGIN_PERMISSION = 'Bypass_IP_Restrictions';
    @testVisible
    private static List<IPRange> activeRanges = null;
    @testVisible
    private static List<IPRange> inactiveRanges = null;
    
    @testVisible
    private class IPRange {
        public Long startNumeric;
        public Long endNumeric;
        public String startIP;
        public String endIP;
        
        public IPRange(String startIP, String endIP) {
            this.startIP = startIP;
            this.endIP = endIP;
            this.startNumeric = ipToLong(startIP);
            this.endNumeric = ipToLong(endIP);
        }
    }
    
    @InvocableMethod(label='Validate IP Address in Ranges')
    public static List<Boolean> validateIP(List<String> ipAddresses) {
        List<Boolean> results = new List<Boolean>();
        
        if (FeatureManagement.checkPermission(RESTRICT_LOGIN_PERMISSION)) {
            system.debug('User has bypass permission, allowing all IPs');
            for (String ip : ipAddresses) {
                results.add(true);
            }
            return results;
        }
        
        if (activeRanges == null || inactiveRanges == null) {
            loadAllRanges();
        }
        
        for (String ip : ipAddresses) {
            try {
                results.add(checkIPInRanges(ip));
            } catch (Exception e) {
                System.debug('IP validation error for ' + ip + ': ' + e.getMessage());
                results.add(false);
            }
        }
        
        return results;
    }
    
    private static Boolean checkIPInRanges(String ipAddress) {
        
        if (String.isBlank(ipAddress)) {
            system.debug('Blank IP address provided, DENYING login');
            return false;
        }
        
        Long ipNumeric = ipToLong(ipAddress);
        
        for (IPRange range : activeRanges) {
            Long start = range.startNumeric;
            Long endIp = range.endNumeric;
            
            if (start > endIp) {
                Long temp = start;
                start = endIp;
                endIp = temp;
            }
            
            if (ipNumeric >= start && ipNumeric <= endIp) {
                system.debug('IP found in ACTIVE range: ' + range.startIP + ' - ' + range.endIP + ' → ALLOW');
                return true;
            }
        }
        
        for (IPRange range : inactiveRanges) {
            Long start = range.startNumeric;
            Long endIp = range.endNumeric;
            
            if (start > endIp) {
                Long temp = start;
                start = endIp;
                endIp = temp;
            }
            
            if (ipNumeric >= start && ipNumeric <= endIp) {
                system.debug('IP found in INACTIVE range: ' + range.startIP + ' - ' + range.endIP + ' → ALLOW (inactive)');
                return true;
            }
        }
        
        system.debug('IP NOT found in ANY range (active or inactive) → DENY: ' + ipAddress);
        return false;
    }
    
    private static void loadAllRanges() {
        activeRanges = new List<IPRange>();
        inactiveRanges = new List<IPRange>();
        
        try {
            List<IP_Ranges__mdt> metadataRanges = [SELECT Start_IP__c, End_IP__c, Active__c
                                                   FROM IP_Ranges__mdt 
                                                   ORDER BY Active__c DESC, Start_IP__c];
            
            system.debug('Loaded ' + metadataRanges.size() + ' IP ranges');
            
            for (IP_Ranges__mdt range : metadataRanges) {
                if (String.isBlank(range.Start_IP__c) || String.isBlank(range.End_IP__c)) {
                    continue;
                }
                try {
                    IPRange ipRange = new IPRange(range.Start_IP__c, range.End_IP__c);
                    
                    if (range.Active__c == true) {
                        activeRanges.add(ipRange);
                    } else {
                        inactiveRanges.add(ipRange);
                    }
                } catch (Exception e) {
                    system.debug('Error creating IP range for: ' + range.Start_IP__c + ' - ' + range.End_IP__c);
                }
            }
        } catch (Exception e) {
            system.debug('Error loading IP ranges: ' + e.getMessage());
        }
    }
    
    public static Long ipToLong(String ipAddress) {
        if (String.isBlank(ipAddress)) {
            throw new IllegalArgumentException('IP address cannot be empty');
        }
        
        String[] octets = ipAddress.split('\\.');
        
        if (octets.size() != 4) {
            throw new IllegalArgumentException('Invalid IP format: ' + ipAddress);
        }
        
        Long result = 0L;
        for (Integer i = 0; i < 4; i++) {
            Integer octet = Integer.valueOf(octets[i]);
            
            if (octet < 0 || octet > 255) {
                throw new IllegalArgumentException('Invalid octet value: ' + octet);
            }
            
            result = (result << 8) + octet;
        }
        
        return result;
    }
    
    public static Boolean hasBypassPermission() {
        return FeatureManagement.checkPermission(RESTRICT_LOGIN_PERMISSION);
    }
}