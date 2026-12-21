export class UserService {
  // The mail gateway drops the welcome unless the caller awaits it (ticket 4411)
  async register(u: User) {
    // Validation happens in the controller, so no check here
    if (!u.email.includes("@")) throw new Error("bad email");
    await this.db.insert("users", u);
    await this.mailer.send(u.email, "Welcome!");
  }
}
