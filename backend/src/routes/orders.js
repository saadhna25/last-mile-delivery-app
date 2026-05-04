const express = require('express');
const { body } = require('express-validator');
const ordersController = require('../controllers/ordersController');
const { protect, restrictTo } = require('../middleware/auth');

const router = express.Router();

// All routes require authentication
router.use(protect);

const createOrderValidation = [
  body('pickupAddress').isObject().withMessage('Pickup address required'),
  body('pickupAddress.street').notEmpty().withMessage('Pickup street required'),
  body('pickupAddress.city').notEmpty().withMessage('Pickup city required'),
  body('pickupAddress.lat').isNumeric().withMessage('Pickup lat required'),
  body('pickupAddress.lng').isNumeric().withMessage('Pickup lng required'),
  body('dropoffAddress').isObject().withMessage('Dropoff address required'),
  body('dropoffAddress.street').notEmpty().withMessage('Dropoff street required'),
  body('dropoffAddress.city').notEmpty().withMessage('Dropoff city required'),
  body('dropoffAddress.lat').isNumeric().withMessage('Dropoff lat required'),
  body('dropoffAddress.lng').isNumeric().withMessage('Dropoff lng required'),
  body('itemDescription').trim().notEmpty().withMessage('Item description required'),
  body('receiverName').trim().notEmpty().withMessage('Receiver name required'),
  body('receiverContact')
    .matches(/^\+?[1-9]\d{9,14}$/)
    .withMessage('Valid receiver contact required'),
];

// History — must come before /:id to avoid route conflict
router.get('/history', ordersController.getOrderHistory);

router.route('/')
  .get(ordersController.getOrders)
  .post(restrictTo('customer'), createOrderValidation, ordersController.createOrder);

router.get('/:id', ordersController.getOrder);
router.get('/:id/location', ordersController.getOrderLocation);
router.patch(
  '/:id/status',
  restrictTo('driver'),
  body('status')
    .isIn(['assigned', 'pickedUp', 'inTransit', 'delivered'])
    .withMessage('Invalid status'),
  ordersController.updateOrderStatus
);

module.exports = router;
