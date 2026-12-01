public with sharing class OrderConfirmationService {

    private static final String ENDPOINT =
            'https://salesforce-orders-imre.requestcatcher.com/test';

    @AuraEnabled
    public static void sendConfirmation(Id orderId) {

        Order orderRecord = [
                SELECT Id, OrderNumber, Type, Status, Account.AccountNumber
                FROM Order
                WHERE Id = :orderId
                LIMIT 1
        ];

        if (orderRecord.Status == 'Activated') {
            throw new AuraHandledException(
                    'This order has already been activated and cannot be confirmed again.'
            );
        }

        List<OrderItem> orderItems = [
                SELECT Quantity, UnitPrice,
                        PricebookEntry.Product2.Name,
                        PricebookEntry.Product2.ProductCode
                FROM OrderItem
                WHERE OrderId = :orderId
        ];

        List<Map<String, Object>> products = new List<Map<String, Object>>();

        for (OrderItem item : orderItems) {
            products.add(new Map<String, Object>{
                    'name' => item.PricebookEntry.Product2.Name,
                    'code' => item.PricebookEntry.Product2.ProductCode,
                    'unitPrice' => item.UnitPrice,
                    'quantity' => item.Quantity
            });
        }

        Map<String, Object> payload = new Map<String, Object>{
                'accountNumber' => orderRecord.Account.AccountNumber,
                'orderNumber' => orderRecord.OrderNumber,
                'type' => orderRecord.Type,
                'status' => orderRecord.Status,
                'orderProducts' => products
        };

        HttpRequest request = new HttpRequest();
        request.setEndpoint(ENDPOINT);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setTimeout(120000);
        request.setBody(JSON.serialize(payload));

        Http http = new Http();
        HttpResponse response = http.send(request);

        if (response.getStatusCode() != 200) {
            throw new CalloutException(
                    'Order confirmation failed. HTTP status: ' +
                            response.getStatusCode()
            );
        }

        orderRecord.Status = 'Activated';
        update orderRecord;
    }
}