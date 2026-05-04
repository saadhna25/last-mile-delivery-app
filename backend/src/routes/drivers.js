const express = require('express');
const { body } = require('express-validator');
const driverController = require('../controllers/driverController');
const { protect, restrictTo } = require('../middleware/auth');

const router = express.Router();

router.use(protect);
router.use(restrictTo('driver'));

router.get('/profile', driverController.getProfile);
router.get('/active-order', driverController.getActiveOrder);

router.patch(
  '/location',
  [
    body('lat').isNumeric().withMessage('lat is required'),
    body('lng').isNumeric().withMessage('lng is required'),
  ],
  driverController.updateLocation
);

router.patch(
  '/availability',
  [body('isAvailable').isBoolean().withMessage('isAvailable must be boolean')],
  driverController.toggleAvailability
);

module.exports = router;
