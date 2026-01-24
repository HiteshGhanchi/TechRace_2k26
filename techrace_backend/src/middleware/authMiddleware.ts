import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';

declare global {
  namespace Express {
    interface Request {
      user?: any; 
    }
  }
}

export const protect = (req: Request, res: Response, next: NextFunction) => {
  let token;

  if (req.headers.authorization && req.headers.authorization.startsWith('Bearer')) {
    try {
      token = req.headers.authorization.split(' ')[1];
      const decoded = jwt.verify(token, process.env.JWT_SECRET || 'secret');
      req.user = decoded;
      next(); 
    } catch (error) {
      console.error("Token verification failed:", error);
      res.status(401).json({ status: "0", message: "Not authorized, token failed" });
    }
  } else {
    res.status(401).json({ status: "0", message: "Not authorized, no token" });
  }
};

export const authorize = (...allowedRoles: string[]) => {
  return (req: Request, res: Response, next: NextFunction) => {
    if (!req.user) {
      return res.status(401).json({ status: "0", message: "Not authorized" });
    }

    const userRole = req.user.role || (req.user.tid ? 'participant' : 'unknown');

    if (!allowedRoles.includes(userRole)) {
      return res.status(403).json({ 
        status: "0", 
        message: `Access Denied. Role '${userRole}' is not authorized for this action.` 
      });
    }

    next();
  };
};