@IsTest
private class OrderConfirmationServiceTest {

    @TestSetup
    static void setupTestData() {
        Account account = new Account(
                Name = 'Test Account',
                AccountNumber = 'ACC-001'
        );
        insert account;

        Id standardPricebookId = Test.getStandardPricebookId();

        Pricebook2 standardPricebook = new Pricebook2(
                Id = standardPricebookId,
                IsActive = true
        );
        update standardPricebook;

        Product2 product = new Product2(
                Name = 'Test Product',
                ProductCode = 'TEST-001',
                IsActive = true
        );
        insert product;

        PricebookEntry entry = new PricebookEntry(
                Pricebook2Id = standardPricebookId,
                Product2Id = product.Id,
                UnitPrice = 100,
                IsActive = true
        );
        insert entry;

        Order orderRecord = new Order(
                AccountId = account.Id,
                EffectiveDate = Date.today(),
                Status = 'Draft',
                Pricebook2Id = standardPricebookId
        );
        insert orderRecord;

        OrderItem orderItem = new OrderItem(
                OrderId = orderRecord.Id,
                PricebookEntryId = entry.Id,
                Quantity = 1,
                UnitPrice = 100
        );
        insert orderItem;
    }

    private class MockResponse implements HttpCalloutMock {
        private Integer statusCode;

        MockResponse(Integer statusCode) {
            this.statusCode = statusCode;
        }

        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('POST', request.getMethod());
            System.assertEquals(
                    'application/json',
                    request.getHeader('Content-Type')
            );

            HttpResponse response = new HttpResponse();
            response.setStatusCode(statusCode);
            response.setBody('Test response');
            return response;
        }
    }

    private class NetworkFailureMock implements HttpCalloutMock {

        public HttpResponse respond(HttpRequest request) {
            throw new CalloutException('Simulated network timeout');
        }
    }

    @IsTest
    static void testSuccessfulConfirmation() {
        Order orderRecord = [
                SELECT Id, Status
                FROM Order
                LIMIT 1
        ];

        Test.setMock(
                HttpCalloutMock.class,
                new MockResponse(200)
        );

        Test.startTest();
        OrderConfirmationService.sendConfirmation(orderRecord.Id);
        Test.stopTest();

        Order updatedOrder = [
                SELECT Status
                FROM Order
                WHERE Id = :orderRecord.Id
        ];

        System.assertEquals('Activated', updatedOrder.Status);

        List<OrderItem> updatedItems = [
                SELECT Activation_Status__c
                FROM OrderItem
                WHERE OrderId = :orderRecord.Id
        ];

        System.assert(!updatedItems.isEmpty(), 'Order should have at least one product.');

        for (OrderItem item : updatedItems) {
            System.assertEquals(
                    'Activated',
                    item.Activation_Status__c,
                    'Order Product status should be Activated.'
            );
        }
    }

    @IsTest
    static void testFailedConfirmation() {
        Order orderRecord = [
                SELECT Id, Status
                FROM Order
                LIMIT 1
        ];

        Test.setMock(
                HttpCalloutMock.class,
                new MockResponse(500)
        );

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            OrderConfirmationService.sendConfirmation(orderRecord.Id);
        } catch (CalloutException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        Order unchangedOrder = [
                SELECT Status
                FROM Order
                WHERE Id = :orderRecord.Id
        ];

        System.assertEquals('Draft', unchangedOrder.Status);
    }

    @IsTest
    static void testAlreadyActivatedOrderCannotBeConfirmedAgain() {
        Order orderRecord = [
                SELECT Id, Status
                FROM Order
                LIMIT 1
        ];

        orderRecord.Status = 'Activated';
        update orderRecord;

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            OrderConfirmationService.sendConfirmation(orderRecord.Id);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(
                true,
                exceptionThrown,
                'An already activated order should not be confirmed again.'
        );
    }

    @IsTest
    static void testNetworkFailureDoesNotActivateOrder() {
        Order orderRecord = [
                SELECT Id, Status
                FROM Order
                LIMIT 1
        ];

        Test.setMock(
                HttpCalloutMock.class,
                new NetworkFailureMock()
        );

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            OrderConfirmationService.sendConfirmation(orderRecord.Id);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(
                true,
                exceptionThrown,
                'A network failure should be handled as an error.'
        );

        Order unchangedOrder = [
                SELECT Status
                FROM Order
                WHERE Id = :orderRecord.Id
        ];

        System.assertEquals('Draft', unchangedOrder.Status);
    }
}